import Foundation

// MARK: - Модели

struct UserProfile: Codable {
    let id: Int
    let email: String
    let fullName: String
    let iin: String?
    let phone: String?
    let organization: String?
    let role: String
    enum CodingKeys: String, CodingKey {
        case id, email, iin, phone, organization, role
        case fullName = "full_name"
    }
}

struct AuthResponse: Codable {
    let accessToken: String
    let refreshToken: String
    let user: UserProfile
    enum CodingKeys: String, CodingKey {
        case user
        case accessToken  = "access_token"
        case refreshToken = "refresh_token"
    }
}

struct BookingModel: Codable, Identifiable {
    let id: Int
    var fullName: String
    var purpose: String
    var purposeDisplay: String
    var fund: String
    var visitDate: String
    var timeSlot: String
    var hall: String
    var comment: String
    var status: String
    var statusDisplay: String
    var rejectionReason: String
    var createdAt: String
    enum CodingKeys: String, CodingKey {
        case id, purpose, fund, hall, comment, status
        case fullName        = "full_name"
        case purposeDisplay  = "purpose_display"
        case visitDate       = "visit_date"
        case timeSlot        = "time_slot"
        case statusDisplay   = "status_display"
        case rejectionReason = "rejection_reason"
        case createdAt       = "created_at"
    }
    var bookingStatus: BookingStatus {
        switch status {
        case "CONFIRMED": return .confirmed
        case "REJECTED":  return .rejected
        case "CANCELLED": return .cancelled
        default:          return .pending
        }
    }
}

struct SlotModel: Codable {
    let id: Int
    let date: String
    let timeSlot: String
    let hall: String
    let availableCount: Int
    let isBlocked: Bool
    enum CodingKeys: String, CodingKey {
        case id, date, hall
        case timeSlot      = "time_slot"
        case availableCount = "available_count"
        case isBlocked     = "is_blocked"
    }
}

enum BookingStatus {
    case pending, confirmed, rejected, cancelled
    var title: String {
        switch self {
        case .pending:   return "На рассмотрении"
        case .confirmed: return "Подтверждено"
        case .rejected:  return "Отказано"
        case .cancelled: return "Отменено"
        }
    }
}

// MARK: - APIClient

final class APIClient {
    static let shared = APIClient()
    private init() {}

    // ⚠️ Замените на IP вашего сервера когда запустите Docker
    // Для симулятора: http://localhost:8000
    // Для реального устройства: http://ВАШ_IP:8000
    var baseURL = "http://localhost:8000/api/v1"

    private var accessToken: String? {
        get { UserDefaults.standard.string(forKey: "accessToken") }
        set { UserDefaults.standard.set(newValue, forKey: "accessToken") }
    }
    private var refreshToken: String? {
        get { UserDefaults.standard.string(forKey: "refreshToken") }
        set { UserDefaults.standard.set(newValue, forKey: "refreshToken") }
    }
    var currentUser: UserProfile? {
        get {
            guard let d = UserDefaults.standard.data(forKey: "currentUser") else { return nil }
            return try? JSONDecoder().decode(UserProfile.self, from: d)
        }
        set {
            UserDefaults.standard.set(try? JSONEncoder().encode(newValue), forKey: "currentUser")
        }
    }
    var isLoggedIn: Bool { accessToken != nil }

    func saveAuth(_ response: AuthResponse) {
        accessToken  = response.accessToken
        refreshToken = response.refreshToken
        currentUser  = response.user
    }

    func logout() {
        accessToken  = nil
        refreshToken = nil
        currentUser  = nil
    }

    // MARK: - Generic request

    private func request<T: Decodable>(
        path: String, method: String = "GET",
        body: Encodable? = nil, requiresAuth: Bool = true,
        completion: @escaping (Result<T, Error>) -> Void
    ) {
        guard let url = URL(string: "\(baseURL)\(path)") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if requiresAuth, let token = accessToken {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body = body {
            req.httpBody = try? JSONEncoder().encode(body)
        }
        URLSession.shared.dataTask(with: req) { data, resp, error in
            DispatchQueue.main.async {
                if let error = error { completion(.failure(error)); return }
                guard let data = data else { return }
                let decoder = JSONDecoder()
                if let decoded = try? decoder.decode(T.self, from: data) {
                    completion(.success(decoded))
                } else {
                    // Парсим разные форматы ошибок Django
                    var errorMsg = "Ошибка сервера"
                    if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                        if let msg = json["message"] as? String { errorMsg = msg }
                        else if let msg = json["detail"] as? String { errorMsg = msg }
                        else if let arr = json["time_slot"] as? [String], let first = arr.first { errorMsg = first }
                        else if let arr = json["non_field_errors"] as? [String], let first = arr.first { errorMsg = first }
                        else {
                            // Берём первое поле с ошибкой
                            for (_, val) in json {
                                if let arr = val as? [String], let first = arr.first { errorMsg = first; break }
                                if let str = val as? String { errorMsg = str; break }
                            }
                        }
                    }
                    completion(.failure(NSError(domain: "", code: 400,
                        userInfo: [NSLocalizedDescriptionKey: errorMsg])))
                }
            }
        }.resume()
    }

    // MARK: - Auth endpoints

    func login(email: String, password: String, completion: @escaping (Result<AuthResponse, Error>) -> Void) {
        struct Body: Encodable { let email, password: String }
        request(path: "/auth/login/", method: "POST", body: Body(email: email, password: password),
                requiresAuth: false, completion: completion)
    }

    func register(fullName: String, email: String, password: String,
                  iin: String?, phone: String?,
                  completion: @escaping (Result<AuthResponse, Error>) -> Void) {
        struct Body: Encodable {
            let email, password: String
            let full_name: String
            let iin, phone: String?
        }
        request(path: "/auth/register/", method: "POST",
                body: Body(email: email, password: password, full_name: fullName, iin: iin, phone: phone),
                requiresAuth: false, completion: completion)
    }

    // MARK: - Booking endpoints

    func getMyBookings(completion: @escaping (Result<[BookingModel], Error>) -> Void) {
        request(path: "/bookings/", completion: completion)
    }

    func createBooking(fullName: String, purpose: String, fund: String,
                       visitDate: String, timeSlot: String, hall: String, comment: String,
                       completion: @escaping (Result<BookingModel, Error>) -> Void) {
        struct Body: Encodable {
            let full_name, purpose, fund, visit_date, time_slot, hall, comment: String
        }
        request(path: "/bookings/", method: "POST",
                body: Body(full_name: fullName, purpose: purpose, fund: fund,
                           visit_date: visitDate, time_slot: timeSlot, hall: hall, comment: comment),
                completion: completion)
    }

    func cancelBooking(id: Int, completion: @escaping (Result<[String: String], Error>) -> Void) {
        request(path: "/bookings/\(id)/", method: "DELETE", completion: completion)
    }

    func getSlots(date: String? = nil, completion: @escaping (Result<[SlotModel], Error>) -> Void) {
        let path = date != nil ? "/bookings/slots/?date=\(date!)" : "/bookings/slots/"
        request(path: path, completion: completion)
    }

    // MARK: - Admin endpoints

    func getAdminBookings(status: String? = nil, completion: @escaping (Result<[BookingModel], Error>) -> Void) {
        let path = status != nil ? "/bookings/admin/?status=\(status!)" : "/bookings/admin/"
        request(path: path, completion: completion)
    }

    func updateBookingStatus(id: Int, status: String, reason: String = "",
                             completion: @escaping (Result<BookingModel, Error>) -> Void) {
        struct Body: Encodable { let status: String; let rejection_reason: String }
        request(path: "/bookings/admin/\(id)/", method: "PATCH",
                body: Body(status: status, rejection_reason: reason), completion: completion)
    }

    func updateProfile(fullName: String, phone: String?, iin: String?,
                       completion: @escaping (Result<UserProfile, Error>) -> Void) {
        struct Body: Encodable { let full_name: String; let phone, iin: String? }
        request(path: "/auth/profile/update/", method: "PATCH",
                body: Body(full_name: fullName, phone: phone?.isEmpty == true ? nil : phone,
                           iin: iin?.isEmpty == true ? nil : iin),
                completion: completion)
    }

    func updateBooking(id: Int, fullName: String, purpose: String, fund: String,
                       visitDate: String, timeSlot: String, hall: String, comment: String,
                       completion: @escaping (Result<BookingModel, Error>) -> Void) {
        struct Body: Encodable {
            let full_name, purpose, fund, visit_date, time_slot, hall, comment: String
        }
        request(path: "/bookings/\(id)/update/", method: "PATCH",
                body: Body(full_name: fullName, purpose: purpose, fund: fund,
                           visit_date: visitDate, time_slot: timeSlot, hall: hall, comment: comment),
                completion: completion)
    }
}
