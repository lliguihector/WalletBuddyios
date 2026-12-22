//
//  APIService.swift
//  WalletBuddy
//
//  Created by Hector Lliguichuzca on 7/28/25.
//
import Foundation
import UIKit

//Decode backend error response 
struct ErrorResponse: Decodable{
    let error: String
}
//Enumeration for checkin
enum APIError: Error{
    case invalidURL
    case encodingError
    case decodingError
    case networkError(Error)
    case unauthorized
    case serverError(statusCode: Int, message: String?)
}




enum CheckoutError: Error {
    case invalidURL
    case networkError(Error)
    case alreadyCheckedOut
    case noCheckinFound
    case serverError(message: String?)
}

final class ApiService {
    
    static let shared = ApiService()
    private init() {}
    
    //MARK: LOGIN/LOGOUT/STATE
    func verifyUser(withToken token: String) async -> Result<AppUser, APIError> {

        
        
        //URL
        guard let url = URL(string: Constants.checkInOrCreateEndPoint) else {
            print("❌ Invalid URL")
            return .failure(.invalidURL)
        }


        var request = URLRequest(url: url)

        request.httpMethod = "POST"
        request.setValue("application/json",forHTTPHeaderField: "Content-Type")

        request.setValue( "Bearer \(token)",forHTTPHeaderField: "Authorization")


        do {

            let (data, response) = try await URLSession.shared.data(
                for: request
            )


            guard let httpResponse = response as? HTTPURLResponse else {
                print("❌ Invalid response")
                return .failure(.serverError(statusCode: -1,message: "Invalid server response."))
            }


            switch httpResponse.statusCode {

            // MARK: - Success

            case 200...299:

                do {

                    let json = try JSONSerialization.jsonObject(
                        with: data,
                        options: []
                    )

                    print("JSON -> \(json)")


                    let user = try JSONDecoder().decode(
                        AppUser.self,
                        from: data
                    )

                    return .success(user)

                } catch {

                    print(
                        "❌ Failed to decode AppUser:",
                        error
                    )

                    return .failure(.decodingError)
                }


            // MARK: - Unauthorized

            case 401:

                print(
                    "⚠️ Unauthorized: Invalid or expired token"
                )

                return .failure(.unauthorized)


            // MARK: - Server Error

            case 500...599:

                let message = String(
                    data: data,
                    encoding: .utf8
                )

                print(
                    "❌ Server error:",
                    httpResponse.statusCode
                )

                return .failure(
                    .serverError(
                        statusCode: httpResponse.statusCode,
                        message: message
                    )
                )


            // MARK: - Other Status Codes

            default:

                let message = String(
                    data: data,
                    encoding: .utf8
                )

                print(
                    "⚠️ Server responded with status:",
                    httpResponse.statusCode
                )

                return .failure(
                    .serverError(
                        statusCode: httpResponse.statusCode,
                        message: message
                    )
                )
            }


        } catch {

            print(
                "❌ Network error:",
                error.localizedDescription
            )

            return .failure(
                .networkError(error)
            )
        }
    }
    
    //Admin registration + email verification email sent NOTE: move to AuthService.swift
    func registerAdmin(firstName: String,lastName: String,email: String,password: String) async -> Result<RegisterAdminResponse, APIError> {

        // URL
        guard let url = URL(string: Constants.registerAdmin) else {
            return .failure(.invalidURL)
        }

        // Request body
        let body = RegisterAdminRequest(
            firstName: firstName,
            lastName: lastName,
            email: email,
            password: password
        )

        // Create request
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // Encode JSON
        do {
            request.httpBody = try JSONEncoder().encode(body)
        } catch {
            return .failure(.encodingError)
        }

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                return .failure(.serverError(statusCode: -1, message: "Invalid response"))
            }

            switch httpResponse.statusCode {

            case 200...299:
                do {
                    let decodedResponse = try JSONDecoder().decode(
                        RegisterAdminResponse.self,
                        from: data
                    )
                    return .success(decodedResponse)
                } catch {
                    return .failure(.decodingError)
                }

            default:
                let errorResponse = try? JSONDecoder().decode(
                    RegisterAdminResponse.self,
                    from: data
                )

                return .failure(
                    .serverError(
                        statusCode: httpResponse.statusCode,
                        message: errorResponse?.message
                    )
                )
            }

        } catch {
            return .failure(.networkError(error))
        }
    }
           
 
    //MARK: - Email Verification Check
    func checkEmailVerification(withToken token: String) async -> Result<EmailVerificationResponse, APIError> {

        guard let url = URL(string: Constants.verifyEmailEndPoint) else {
            print("❌ Invalid URL: \(Constants.verifyEmailEndPoint)")
            return .failure(.invalidURL)
        }

        print("🌐 API Request URL: \(url.absoluteString)")

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")


        print("📤 Sending Request:")
        print("Method: \(request.httpMethod ?? "")")
        print("Headers: \(request.allHTTPHeaderFields ?? [:])")
        print("Token length: \(token.count)")


        do {
            let (data, response) = try await URLSession.shared.data(for: request)


            guard let httpResponse = response as? HTTPURLResponse else {
                print("❌ Invalid HTTP Response")
                return .failure(.serverError(statusCode: -1, message: "Invalid response"))
            }


            print("📥 Response Status Code: \(httpResponse.statusCode)")


            // Print raw server response
            if let responseString = String(data: data, encoding: .utf8) {
                print("📄 Raw Response:")
                print(responseString)
            } else {
                print("⚠️ Could not convert response data to string")
            }


            guard (200...299).contains(httpResponse.statusCode) else {

                print("❌ Server returned error status code: \(httpResponse.statusCode)")


                if let errorResponse = try? JSONDecoder().decode(ErrorResponse.self, from: data) {

                    print("🔥 Server Error Message: \(errorResponse.error)")

                    return .failure(
                        .serverError(
                            statusCode: httpResponse.statusCode,
                            message: errorResponse.error
                        )
                    )

                } else {

                    let message = String(data: data, encoding: .utf8) ?? "Unknown error"

                    print("🔥 Unknown Server Error:")
                    print(message)

                    return .failure(
                        .serverError(
                            statusCode: httpResponse.statusCode,
                            message: message
                        )
                    )
                }
            }


            do {
                let decodedResponse = try JSONDecoder().decode(
                    EmailVerificationResponse.self,
                    from: data
                )

                print("✅ Email verification response decoded successfully:")
                print(decodedResponse)

                return .success(decodedResponse)

            } catch {

                print("❌ JSON Decoding Failed")
                print("Error: \(error)")

                if let responseString = String(data: data, encoding: .utf8) {
                    print("Response that failed decoding:")
                    print(responseString)
                }

                return .failure(.decodingError)
            }


        } catch {

            print("❌ Network Request Failed")
            print("Error: \(error.localizedDescription)")

            return .failure(.networkError(error))
        }
    }
        
    //MARK: - Resend Email Verification Link
    func resendEmailVerification(token: String) async -> Result<APIResponse, APIError>{
        
        guard let url = URL(string: Constants.resendEmailVerificationEndPoint) else {
              return .failure(.invalidURL)
          }

          var request = URLRequest(url: url)
          request.httpMethod = "POST"

          request.setValue("application/json", forHTTPHeaderField: "Content-Type")
          request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

          do {

              let (data, response) = try await URLSession.shared.data(for: request)

              guard let httpResponse = response as? HTTPURLResponse else {
                  return .failure(
                      .serverError(
                          statusCode: -1,
                          message: "Invalid server response."
                      )
                  )
              }

              let decoder = JSONDecoder()

              switch httpResponse.statusCode {

              case 200...299:

                  let apiResponse = try decoder.decode(APIResponse.self, from: data)
                  return .success(apiResponse)

              default:

                  let errorResponse = try? decoder.decode(APIResponse.self, from: data)

                  return .failure(
                      .serverError(
                          statusCode: httpResponse.statusCode,
                          message: errorResponse?.message
                      )
                  )
              }

          } catch let decodingError as DecodingError {

              print("Decoding Error:", decodingError)
              return .failure(.decodingError)

          } catch {

              print("Network Error:", error.localizedDescription)
              return .failure(.networkError(error))
          }
        
        
    }
    
    
    
    //MARK: - Fetch industures
    func fetchIndustries() async -> Result<IndustriesResponse, APIError> {

        guard let url = URL(string: Constants.getIndustriesMetaDataEndPoint) else {
            return .failure(.invalidURL)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 10   // fail fast so the fallback list is used quickly

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                return .failure(.networkError(URLError(.badServerResponse)))
            }

            switch httpResponse.statusCode {

            case 200...299:
                do {
                    let decoded = try JSONDecoder().decode(IndustriesResponse.self, from: data)
                    return .success(decoded)
                } catch {
                    return .failure(.decodingError)
                }

            case 401:
                return .failure(.unauthorized)

            default:
                let message = try? JSONDecoder().decode(APIErrorResponse.self, from: data).message
                return .failure(.serverError(statusCode: httpResponse.statusCode, message: message))
            }

        } catch {
            return .failure(.networkError(error))
        }
    }
    
    
    
    
    // MARK: - Create Organization
    func createOrganization(token: String,name: String,industry: String,email: String,phone: String?,website:String?) async -> Result<CreateOrganizationResponse, APIError>{

        print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
        print("🏢 CREATE ORGANIZATION REQUEST STARTED")
        print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")

        // MARK: - URL
        guard let url = URL(
            string: Constants.createOrganizationEndPoint
        ) else {

            print("❌ Invalid create organization URL")
            print("❌ URL String:", Constants.createOrganizationEndPoint)

            return .failure(.invalidURL)
        }

        print("🌐 URL:", url.absoluteString)


        // MARK: - Request
        var request = URLRequest(url: url)

        request.httpMethod = "POST"

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )

        request.setValue(
            "Bearer \(token)",
            forHTTPHeaderField: "Authorization"
        )

        print("📡 HTTP Method: POST")
        print("🔐 Authorization header added")
        // IMPORTANT: Do NOT print the actual token.


        // MARK: - Request Body
        let body = CreateOrganizationRequest(
            name: name,
            industry: industry,
            email: email,
            phone: phone,
            website: website
        )

        print("📦 Organization Request:")
        print("   Name:", name)
        print("   Industry:", industry)
        print("   Email:", email)
        print("   Phone:", phone ?? "nil")
        print("   Website:", website ?? "nil")


        // MARK: - Encode Body
        do {

            request.httpBody = try JSONEncoder().encode(body)

            print("✅ Request body encoded successfully")

            // Print actual JSON being sent
            if let httpBody = request.httpBody,
               let jsonString = String(data: httpBody, encoding: .utf8) {

                print("📤 JSON SENT TO SERVER:")
                print(jsonString)
            }

        } catch {

            print("❌ ORGANIZATION ENCODING ERROR")
            print("❌ Error:", error)
            print("❌ Description:", error.localizedDescription)

            return .failure(.encodingError)
        }


        // MARK: - API Request
        do {

            print("🚀 Sending create organization request...")

            let (data, response) = try await URLSession.shared.data(
                for: request
            )

            print("📥 Server response received")


            // MARK: - Validate HTTP Response
            guard let httpResponse = response as? HTTPURLResponse else {

                print("❌ INVALID HTTP RESPONSE")
                print("❌ Response:", response)

                return .failure(
                    .serverError(
                        statusCode: -1,
                        message: "Invalid server response."
                    )
                )
            }


            // MARK: - Debug HTTP Response

            print("📶 HTTP STATUS CODE:", httpResponse.statusCode)

            // Print response body
            if let rawResponse = String(data: data, encoding: .utf8) {

                print("📥 RAW SERVER RESPONSE:")
                print(rawResponse)

            } else {

                print("⚠️ Could not convert response data to String")
                print("📦 Response data size:", data.count, "bytes")
            }


            let decoder = JSONDecoder()


            // MARK: - Status Codes
            switch httpResponse.statusCode {

            // MARK: Success
            case 200...299:

                print("✅ CREATE ORGANIZATION REQUEST SUCCESSFUL")

                do {

                    let decodedResponse = try decoder.decode(
                        CreateOrganizationResponse.self,
                        from: data
                    )

                    print("✅ CreateOrganizationResponse decoded successfully")
                    print("🏢 Organization response:", decodedResponse)

                    print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
                    print("🏁 CREATE ORGANIZATION COMPLETED")
                    print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")

                    return .success(decodedResponse)

                } catch {

                    print("❌ ORGANIZATION DECODING ERROR")
                    print("❌ Error:", error)
                    print("❌ Description:", error.localizedDescription)

                    if let decodingError = error as? DecodingError {

                        switch decodingError {

                        case .keyNotFound(let key, let context):
                            print("❌ Missing key:", key.stringValue)
                            print("❌ Context:", context.debugDescription)

                        case .typeMismatch(let type, let context):
                            print("❌ Type mismatch:", type)
                            print("❌ Context:", context.debugDescription)

                        case .valueNotFound(let type, let context):
                            print("❌ Value not found:", type)
                            print("❌ Context:", context.debugDescription)

                        case .dataCorrupted(let context):
                            print("❌ Data corrupted")
                            print("❌ Context:", context.debugDescription)

                        @unknown default:
                            print("❌ Unknown decoding error")
                        }
                    }

                    return .failure(.decodingError)
                }


            // MARK: Unauthorized
            case 401:

                print("🔐 UNAUTHORIZED")
                print("❌ Server returned HTTP 401")
                print("❌ Firebase token may be invalid or expired")

                return .failure(.unauthorized)


            // MARK: Backend Errors
            default:

                print("❌ SERVER ERROR")
                print("❌ Status Code:", httpResponse.statusCode)

                let errorResponse = try? decoder.decode(
                    APIErrorResponse.self,
                    from: data
                )

                if let errorResponse {

                    print("❌ Backend error message:", errorResponse.message)

                } else {

                    print("⚠️ Could not decode APIErrorResponse")

                    if let rawResponse = String(data: data, encoding: .utf8) {
                        print("❌ Raw backend response:", rawResponse)
                    }
                }

                return .failure(
                    .serverError(
                        statusCode: httpResponse.statusCode,
                        message: errorResponse?.message
                    )
                )
            }

        } catch {

            print("❌ NETWORK ERROR")
            print("❌ Error:", error)
            print("❌ Description:", error.localizedDescription)

            return .failure(
                .networkError(error)
            )
        }
    }

    
    //MARK: - Update Organization Long, Lat, address
    func updateOrganizationLocation(token: String, body: UpdateOrganizationLocationRequest) async -> Result<Void, APIError> {
        
        
        
        // MARK: - URL
        guard let url = URL(string: Constants.UpdateOrganizationLocation) else {
            return .failure(.invalidURL)
        }

        
        var request = URLRequest(url: url)
         request.httpMethod = "PATCH"
         request.setValue("application/json", forHTTPHeaderField: "Content-Type")
         request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
         request.timeoutInterval = 15

         do {
             request.httpBody = try JSONEncoder().encode(body)
         } catch {
             return .failure(.encodingError)
         }

         do {
             let (data, response) = try await URLSession.shared.data(for: request)

             guard let http = response as? HTTPURLResponse else {
                 return .failure(.networkError(URLError(.badServerResponse)))
             }

             switch http.statusCode {
             case 200...299:
                 return .success(())          // saved; nothing to decode

             case 401:
                 return .failure(.unauthorized)

             default:
                 let message = try? JSONDecoder().decode(APIErrorResponse.self, from: data).message
                 return .failure(.serverError(statusCode: http.statusCode, message: message))
             }

         } catch {
             return .failure(.networkError(error))
         }
        
        
    }
    
    //MARK: - Claim Beacon
    func claimBeacon(token: String, code: String) async -> Result<Beacon, APIError> {
     
        guard let url = URL(string: Constants.claimBeacon)else {
            return .failure(.invalidURL)
        }
        
        var request = URLRequest(url: url)
         request.httpMethod = "POST"
         request.setValue("application/json", forHTTPHeaderField: "Content-Type")
         request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
         request.timeoutInterval = 15
        
        do {
            request.httpBody = try JSONEncoder().encode(["claimCode": code])
        } catch {
            return .failure(.encodingError)
        }

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let http = response as? HTTPURLResponse else {
                return .failure(.networkError(URLError(.badServerResponse)))
            }

            switch http.statusCode {
            case 200..<300:
                do {
                    let beacon = try JSONDecoder().decode(Beacon.self, from: data)
                    print("Beacon Successfully claimed API Respond with: \(beacon)")
                    return .success(beacon)
                } catch {
                    return .failure(.decodingError)
                }

            case 401:
                return .failure(.unauthorized)

            default:
                // 400 invalid code, 403 not an admin, 404 not found, 409 already registered
                print("Claim failed:", http.statusCode, String(data: data, encoding: .utf8) ?? "")
                let message = try? JSONDecoder().decode(APIErrorResponse.self, from: data).message
                return .failure(.serverError(statusCode: http.statusCode, message: message))
            }
        } catch {
            return .failure(.networkError(error))
        }
    }
    
    //MARK: - Update Beacon (name, icon)
    func updateBeacon(token: String, id: String, body: UpdateBeaconRequest) async -> Result<Beacon, APIError> {
    print("Beacon Update Icond and Name Endpoint Called: ID:\(id) body:\(body)")
        // ADJUST: Constants.beacons should be "<your base URL>/api/beacons" (no trailing slash)
        guard let url = URL(string: "\(Constants.UpdateBeaconNameAndIcon)/\(id)") else {
            print("URL Error")
            return .failure(.invalidURL)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 15

        do {
            request.httpBody = try JSONEncoder().encode(body)
        } catch {
            print("Encoding Error")
            return .failure(.encodingError)
           
        }

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let http = response as? HTTPURLResponse else {
                return .failure(.networkError(URLError(.badServerResponse)))
            }

            switch http.statusCode {
            case 200..<300:
                do {
                    let beacon = try JSONDecoder().decode(Beacon.self, from: data)
                    return .success(beacon)
                } catch {
                    print("Decoding Error")
                    return .failure(.decodingError)
                }

            case 401:
                print("Unauthorized Error")
                return .failure(.unauthorized)

            default:
                // 400 invalid value, 403 not an admin, 404 not found
                let message = try? JSONDecoder().decode(APIErrorResponse.self, from: data).message
                return .failure(.serverError(statusCode: http.statusCode, message: message))
            }
        } catch {
            print("Network Error \(error)")
            return .failure(.networkError(error))
        }
    }

    //MARK: - Complete Admin Onboarding step set onboardingStatus = .completed
    func completeOnboarding(token: String) async -> Result<Void, APIError>{
        
        guard let url = URL(string: Constants.completeOnboarding)else{
            return .failure(.invalidURL)
        }
        
        var request = URLRequest(url: url)
                request.httpMethod = "PATCH"
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
                request.timeoutInterval = 15
        
        
        
        do{
            
            let (data, response) = try await URLSession.shared.data(for: request)
            
            
            guard let http = response as? HTTPURLResponse else{
                return .failure(.networkError(URLError(.badServerResponse)))
            }
            
            switch http.statusCode{
            case 200..<300:
                return .success(())
            case 401: return .failure(.unauthorized)
                
                
                
            default:
                
                let message = try? JSONDecoder().decode(APIErrorResponse.self, from: data).message
                               return .failure(.serverError(statusCode: http.statusCode, message: message))
                
            }
            
            
        }catch{
            return .failure(.networkError(error))
        }
        
        
    }
    
    
    
    
    //MARK: - DASHBOARD
    
    //MARK: - CLOCK IN
    func sendLocationToDB(
        withToken token: String,
        latitude: Double,
        longitude: Double,
        device: DeviceCheckInInfo
    ) async -> Result<APIResponse, APIError> {

        guard let url = URL(
            string: Constants.checkInEndPoint
        ) else {
            return .failure(.invalidURL)
        }

        let body = CheckInRequest(
            lat: latitude,
            lng: longitude,
            device: device
        )

        let httpBody: Data

        do {
            httpBody = try JSONEncoder().encode(body)
        } catch {
            print("❌ Encoding error: \(error)")
            return .failure(.encodingError)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = httpBody

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )

        request.setValue(
            "Bearer \(token)",
            forHTTPHeaderField: "Authorization"
        )

        do {
            let (data, response) = try await URLSession.shared.data(
                for: request
            )

            guard let httpResponse = response as? HTTPURLResponse else {
                return .failure(
                    .serverError(
                        statusCode: -1,
                        message: "Invalid server response."
                    )
                )
            }

            print("📶 Clock-in status: \(httpResponse.statusCode)")

            let decoder = JSONDecoder()

            // Try decoding the API response regardless of status code.
            let apiResponse = try? decoder.decode(
                APIResponse.self,
                from: data
            )

            if httpResponse.statusCode == 401 {
                return .failure(.unauthorized)
            }

            guard (200...299).contains(httpResponse.statusCode) else {
                let message =
                    apiResponse?.message
                    ?? String(data: data, encoding: .utf8)
                    ?? "The server rejected the request."

                print("❌ Clock-in rejected: \(message)")

                return .failure(
                    .serverError(
                        statusCode: httpResponse.statusCode,
                        message: message
                    )
                )
            }

            guard let apiResponse else {
                if let rawJSON = String(data: data, encoding: .utf8) {
                    print("❌ Unable to decode response: \(rawJSON)")
                }

                return .failure(.decodingError)
            }

            return .success(apiResponse)

        } catch {
            print("❌ Network error: \(error.localizedDescription)")
            return .failure(.networkError(error))
        }
    }


    // MARK: - CLOCK OUT
    func checkout(firebaseIDToken: String,latitude: Double,longitude: Double,device: DeviceCheckInInfo) async -> Result<APIResponse, APIError> {

        guard let url = URL(string: Constants.checkOutEndPoint) else {
            return .failure(.invalidURL)
        }

        let body = CheckInRequest(
            lat: latitude,
            lng: longitude,
            device: device
        )

        let httpBody: Data

        do {
            httpBody = try JSONEncoder().encode(body)
        } catch {
            return .failure(.encodingError)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )
        request.setValue(
            "Bearer \(firebaseIDToken)",
            forHTTPHeaderField: "Authorization"
        )
        request.httpBody = httpBody

        do {
            let (data, response) = try await URLSession.shared.data(
                for: request
            )

            guard let httpResponse = response as? HTTPURLResponse else {
                return .failure(
                    .serverError(
                        statusCode: 0,
                        message: "Invalid response from server."
                    )
                )
            }

            if httpResponse.statusCode == 401 {
                return .failure(.unauthorized)
            }

            switch httpResponse.statusCode {
            case 200...299:
                do {
                    let apiResponse = try JSONDecoder().decode(
                        APIResponse.self,
                        from: data
                    )

                    return .success(apiResponse)
                } catch {
                    print("Checkout decoding error:", error)
                    print(
                        "Server response:",
                        String(data: data, encoding: .utf8) ?? "Invalid data"
                    )

                    return .failure(.decodingError)
                }

            default:
                let errorResponse = try? JSONDecoder().decode(
                    APIResponse.self,
                    from: data
                )

                return .failure(
                    .serverError(
                        statusCode: httpResponse.statusCode,
                        message: errorResponse?.message
                    )
                )
            }
        } catch {
            return .failure(.networkError(error))
        }
    }
    
    //MARK: GET EMPLOYEE RECENT CHECKIN
    // MARK: - Get Employee Recent Check-In

    func fetchLastCheckin(token: String) async -> Result<LastCheckInResponse, APIError> {

        guard let url = URL(
            string: Constants.getRecentCheckInEndPoint
        ) else {
            return .failure(.invalidURL)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(
            "Bearer \(token)",
            forHTTPHeaderField: "Authorization"
        )
        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )

        do {
            let (data, response) = try await URLSession.shared.data(
                for: request
            )

            guard let httpResponse = response as? HTTPURLResponse else {
                return .failure(
                    .serverError(
                        statusCode: -1,
                        message: "Invalid server response."
                    )
                )
            }

            print("📶 HTTP status code: \(httpResponse.statusCode)")

            // Handle unsuccessful HTTP responses
            guard (200...299).contains(httpResponse.statusCode) else {
                if httpResponse.statusCode == 401 {
                    return .failure(.unauthorized)
                }

                // Your backend returns:
                // { "success": false, "message": "..." }
                let errorResponse = try? JSONDecoder().decode(
                    APIResponse.self,
                    from: data
                )

                let message =
                    errorResponse?.message
                    ?? String(data: data, encoding: .utf8)
                    ?? "The server rejected the request."

                print("❌ Server error: \(message)")

                return .failure(
                    .serverError(
                        statusCode: httpResponse.statusCode,
                        message: message
                    )
                )
            }

            // Decode successful response
            let decoder = JSONDecoder()

            let dateFormatter = DateFormatter()
            dateFormatter.locale = Locale(identifier: "en_US_POSIX")
            dateFormatter.timeZone = TimeZone(secondsFromGMT: 0)
            dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSXXXXX"

            decoder.dateDecodingStrategy = .formatted(dateFormatter)

            do {
                let response = try decoder.decode(
                    LastCheckInResponse.self,
                    from: data
                )

                return .success(response)
            } catch {
                if let json = String(data: data, encoding: .utf8) {
                    print("❌ Raw JSON: \(json)")
                }

                print("❌ Decoding error: \(error)")

                return .failure(.decodingError)
            }

        } catch {
            print("❌ Network error: \(error.localizedDescription)")
            return .failure(.networkError(error))
        }
    }

    //GET ALL Employees ON SITE
     func fetchCheckedInUsers(token: String) async -> Result<[CheckedInUser], APIError> {
         
         // 1️⃣ URL
         guard let url = URL(string: Constants.getAllEmployeesOnSiteEndPoint) else {
         
             return .failure(.invalidURL)
         }
         

         
         var request = URLRequest(url: url)
         request.httpMethod = "GET"
         request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
         
 
         
         do {
             // 2️⃣ Perform network request
             let (data, response) = try await URLSession.shared.data(for: request)
             
             // 3️⃣ Validate HTTP response
             guard let httpResponse = response as? HTTPURLResponse else {
          
                 return .failure(.serverError(statusCode: -1, message: "Invalid response"))
             }
             
             // MARK: - Handle Unauthorized
                 if httpResponse.statusCode == 401 {
                     print("❌ Unauthorized - token may be invalid or expired")
                     return .failure(.unauthorized)
                 }
             
             guard (200...299).contains(httpResponse.statusCode) else {
              
                 
                 if let errorResponse = try? JSONDecoder().decode(ErrorResponse.self, from: data) {
          
                     return .failure(.serverError(statusCode: httpResponse.statusCode, message: errorResponse.error))
                 } else {
                     let message = String(data: data, encoding: .utf8) ?? "Unknown error"
                 
                     return .failure(.serverError(statusCode: httpResponse.statusCode, message: message))
                 }
             }
             
             // 4️⃣ Decode JSON into [CheckedInUser]
             let decoder = JSONDecoder()
             do {
                 let users = try decoder.decode([CheckedInUser].self, from: data)
       
                 return .success(users)
             } catch {
                 if let jsonString = String(data: data, encoding: .utf8) {
                     print("❌ Decoding error. Raw JSON: \(jsonString)")
                 }
                 print("❌ Decoding error: \(error.localizedDescription)")
                 return .failure(.decodingError)
             }
             
         } catch {
             print("❌ Network error: \(error.localizedDescription)")
             return .failure(.networkError(error))
         }
     }
    
    
    
//MARK: OTHER
    //Register Device with backend
    func sendDeviceInfoToAPI(device: Device, completion: @escaping (Result<Void, Error>) -> Void) {
        print("Data sent to API...")
    }

 
}






extension APIError: LocalizedError{
    
    
    var errorDescription: String?{
        switch self {
        case .invalidURL: return "Invalid URL"
        case .encodingError: return "Encoding Error"
        case .decodingError: return "Decoding Error"
        case .networkError: return "Please Check your internet connection."
        case .unauthorized: return "Your session has expired. Please log in again."
        case .serverError(_, let message): return message ?? "An unexpected error occurred."
        }
    }
}
