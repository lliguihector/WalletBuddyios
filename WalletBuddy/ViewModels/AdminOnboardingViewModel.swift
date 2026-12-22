//
//  AdminOnboardingViewModel.swift
//  WalletBuddy
//
//  Created by Hector Lliguichuzca on 7/20/26.
//
import SwiftUI



@MainActor
class AdminOnboardingViewModel: ObservableObject{
    
    @EnvironmentObject var appViewModel: AppViewModel
    
    //MARK: - DEPENDENCIES
    private var apiService = ApiService.shared
    private var firebaseAuthService = FirebaseAuthManager.shared
    private var industriesLoaded = false
    //MARK: - UI Error messages
    @Published var firstNameError: String? = nil
    @Published var lastNameError: String? = nil
    @Published var emailError: String? = nil
    @Published var passwordError: String? = nil
    @Published var confirmPasswordError: String? = nil
    
    //MARK: - UI Error messages Organization View
    @Published var organizationNameError: String? = nil
    @Published var organizationEmailError: String? = nil
    @Published var organizationPhoneNumberError: String? = nil
    @Published var organizationWebsiteUrlError: String? = nil
    @Published var industryError: String?
    //MARK: - Alerts
    @Published var alertTitle = "Error"
    @Published var showAlert = false
    @Published var errorMessage: String? = nil
    
    //MARK: - Onboarding
    @Published var currentStep = 1
    let  totalSteps = 6
    
    //MARK: - Loading
    @Published var isLoading: Bool = false
    
    //MARK: - Account Infromation
    @Published var firstName = ""
    @Published var lastName = ""
    @Published var email = ""
    @Published var password = ""
    @Published var confirmPassword = ""

    
    
    @Published var industries: [Industry] = Industry.fallback
    //MARK: - Organization Inforomation
    @Published var organizationName = ""
    @Published var industry: String = ""
    @Published var organizationEmail = ""
    @Published var organizationPhoneNumber  = ""
    @Published var organizationWebsiteUrl = ""
    //Image 
    @Published var organizationLogo: UIImage?
    
    //CAT errase this from api and here V
    @Published var registerResponse: RegisterAdminResponse?
    
    //MARK: - Firebase / Verification
    @Published var firebaseUID: String?
    @Published var emailVerified = false
    
    
    //MARK: - Create FireBase Admin User
    func createFireBaseUser() async -> Bool{
        
        //1. Validate user Input
        guard validateUserInput() else{
            return false
        }
        
        //Loading Spinner Start
        isLoading = true
        errorMessage = nil
        defer {isLoading = false}
        
        
        let result = await apiService.registerAdmin(firstName: firstName, lastName: lastName, email: email, password: password)
        
        
        
        switch result {
        case .success(let response):
            
            //Save Firebase UID
            firebaseUID = response.firebaseUID
            
            //Login newly created firebsse user
            switch await loginUserwithFirebase(){
                case .success:
                //Register + Firebase login successful
                return true
                case .failure(let message):
                alertTitle = "Firebase Login Failed"
                errorMessage = message
                showAlert = true
               
                return false
        }
            
    case .failure(let error):
        handleAPIError(error)
        return false
        
    }
    }
    //MARK: - Login User to fireBase
    func loginUserwithFirebase() async -> LoginResult{
        
        do{
            
            try await firebaseAuthService.login(email: email, password: password)

//            await appViewModel.userDidLogin() CAT poli
            return .success
        }catch{
            return .failure(error.localizedDescription)
        }
        
    }
    private var isCheckingEmail = false
    
    //MARK: - Verify Email
    func verifyEmail(silent: Bool = false)async{
        
        //Don't run two checks at once (appear + foreground can overlap)
        
        guard !isCheckingEmail else {return}
        
        isCheckingEmail = true
        defer {isCheckingEmail = false}
        
        
        //Only show spinner when not silent
        if !silent {isLoading = true}
        defer{if !silent {isLoading = false}}
        
        

        do{
            //Get Firebase ID token
            guard let idToken = try await firebaseAuthService.getIDToken(forceRefresh: true)else{
                emailVerified = false
                
                if !silent{
                    alertTitle = "Authentication Failed"
                    errorMessage = "Authentication failed. Please log in again."
                    showAlert = true
                }
                
                return
            }
            let result = await apiService.checkEmailVerification(withToken: idToken)
            switch result {

            case .success(let response):

                //Always keep state in sync with the last check
                emailVerified = response.emailVerified
                
                if !response.emailVerified && !silent{
                    
                    alertTitle = "Verification Required"
                    errorMessage = response.message ?? "Please check your email and verify your account."
                    showAlert = true
                    
                }
            case .failure(let error):
                emailVerified = false
                if !silent{
                    handleAPIError(error)
                }
               
            }
        }catch{
            emailVerified = false
            if !silent {
                alertTitle = "Error"
                errorMessage = "Unexpected error: \(error.localizedDescription)"
                showAlert = true
            }
         
        }
    }
    //MARK: - Resend Email Verification
    func resendEmailVerification()async{
        isLoading = true
        defer {isLoading = false}
        
        do{
            //Get Firebase ID token
            guard let idToken = try await firebaseAuthService.getIDToken(forceRefresh: true)else{
                errorMessage = "Authentication failed. Please log in again."
                showAlert = true
                return
            }
            
            let result = await apiService.resendEmailVerification(token: idToken)
            
            
            switch result{
                
            case .success(let response):
                alertTitle = "Email Sent"
                errorMessage = response.message
                showAlert = true
                
            case .failure(let error):
                        handleAPIError(error)
            }
        }catch {
            alertTitle = "Error"
            errorMessage = "Unexpected error: \(error.localizedDescription)"
            showAlert = true
        }
    }
    
    
    //MARK: - Load industures
    func loadIndustries() async {
        print("loadIndustries called")

        let result = await apiService.fetchIndustries()

        switch result {
        case .success(let response):
            print("Industries loaded: \(response.industries.count)")
            if !response.industries.isEmpty {
                industries = response.industries
            }
        case .failure(let error):
            print("Failed to load industries: \(error)")
        }
    }
    
    //MARK: Send Organization Details
    func registerOrganization()async -> Bool{
        
        
        //Validate user Input
        guard validateOrganizationInput() else{
            return false
        }
        
        //Loading State
        isLoading = true
        errorMessage = nil
        defer {isLoading = false}
        
     
          
        do {
            //Get Firebase ID token
            guard let idToken = try await firebaseAuthService.getIDToken(forceRefresh: true)
            else{
                
                alertTitle = "Authentication Error"
                errorMessage = "Authentication failed. Please log in again."
                showAlert = true
                
                return false
            }
                
            
            //Create Organization
                let result = await apiService.createOrganization(token: idToken, name: organizationName, industry: industry, email: organizationEmail, phone: organizationPhoneNumber, website: organizationWebsiteUrl)
                
            
            switch result{
  
            case .success(let response):
                print("Organization Created\(response)")
   
                return true
                
                
            case .failure(let error):
                
               handleAPIError(error)
                
                return false
            }
                
                
            }catch{
                alertTitle = "Error"
                errorMessage = "Unexpected error: \(error.localizedDescription)"
                showAlert = true
                return false
            }
  
    }
    
    //MARK: Send Organization Location to DB
    func registerOrganizationLocation(_ place: PlaceResult?)async -> Bool{
        
        
        //Validate
        
        guard let place = place else{
            alertTitle = "Location Required"
            errorMessage = "Chose your organization to continue."
            showAlert = true
            return false
            
        }
        
        
        guard (-90...90).contains(place.latitude),
                  (-180...180).contains(place.longitude) else {
                alertTitle = "Invalid Location"
                errorMessage = "That location isn't valid. Try choosing it again."
                showAlert = true
                return false
            }

        
        //Loading state
        isLoading = true
        errorMessage = nil
        defer {isLoading = false}

        
        do{
            
            //Get Firebase ID token
            guard let idToken = try await firebaseAuthService.getIDToken(forceRefresh: true)
            else{
                
                alertTitle = "Authentication Error"
                errorMessage = "Authentication failed. Please log in again."
                showAlert = true
                
                return false
            }
            
            
            //Build request from selected place
            let body = UpdateOrganizationLocationRequest(latitude: place.latitude, longitude: place.longitude, address: Address(street: place.street, city: place.city, state: place.state, postalCode: place.postalCode, country: place.country))
            
            
            //API CALL
            let result = await apiService.updateOrganizationLocation(token: idToken, body: body)
            
            switch result{
            case .success:
                return true
                
                
            case .failure(let error):
                handleAPIError(error)
                return false
            }
            
        }catch{
            alertTitle = "Error"
                  errorMessage = "Unexpected error: \(error.localizedDescription)"
                  showAlert = true
            
            
            return false
        }
        
    }
    
    //MARK: Claim Beacon - The code lives in BeaconViewModel
    
    //MARK: - Complte Onboarding step
    func completeBeaconSetup() async -> Bool{
        
        isLoading = true
        errorMessage = nil
        defer {isLoading = false}
        
        do{
            
            //Get Firebase ID token
            guard let idToken = try await firebaseAuthService.getIDToken(forceRefresh: true)
            else{
                
                alertTitle = "Authentication Error"
                errorMessage = "Authentication failed. Please log in again."
                showAlert = true
                
                return false
            }
            
            //API Call
            let result = await apiService.completeOnboarding(token: idToken)
            
            
            switch result {
                
            case .success:
                return true
                
            case .failure(let error):
                handleAPIError(error)
                
                
                return false
                
                
                
            }
            
            
            
        }catch{
            alertTitle = "Error"
            errorMessage = "Unexpected error: \(error.localizedDescription)"
            showAlert = true
            return false
            
        }
    }

    //MARK: Helper Functions
    //Validate user client side input
    func validateUserInput() -> Bool {
        
        
        //Clear previous error
        firstNameError = nil
        lastNameError  = nil
        emailError = nil
        passwordError = nil
        confirmPasswordError = nil
        
        let firstNameResult = AuthValidator.validateFirstName(firstName)
        switch firstNameResult {
            
        case .failure(let message):
            firstNameError = message
            
            return false
            
        case .success:
            break
        }
        
        let lastNameResult = AuthValidator.validateLastName(lastName)
        switch lastNameResult {
            
        case .failure(let message):
            lastNameError = message
            
            return false
            
        case .success:
            break
        }
        //Validate User Input
        let emailResult = AuthValidator.validateEmail(email)
        switch emailResult {
            
        case .failure(let message):
            emailError = message
            
            return false
            
        case .success:
            break
        }
        
        let passwordResult = AuthValidator.validatePassword(password)
        switch passwordResult {
            
        case .failure(let message):
            passwordError = message
            
            return false
            
        case .success:
            break
        }
        
        let matchResult = AuthValidator.validatePasswordMatch(password:password, confirmPassword: confirmPassword)
        
        switch matchResult {
            
        case .failure(let message):
            confirmPasswordError = message
            return false
        
    case .success:
        break
    }
    
    
        
        return true
    }
    //Api Error Handling
    private func handleAPIError(_ error: APIError){
        alertTitle = "Registration Failed"
        
        switch error{
            
        case .invalidURL:
            errorMessage = "Invalid URL."

        case .encodingError:
            errorMessage = "Unable to send your request."

        case .decodingError:
            errorMessage = "Unable to process server response."

        case .networkError:
            errorMessage = "Please check your internet connection."
            
        case .unauthorized:
            alertTitle = "Authentication Error"
            errorMessage = "Your session has expired. Please log in again."

        case .serverError(_, let message):
            errorMessage = message ?? "An unexpected error occurred."
        }
        
        showAlert = true
    }
    
    
    func validateOrganizationInput() -> Bool{
        
        //Clear the previous errors
        organizationNameError = nil
        industryError = nil
        organizationEmailError = nil
        organizationPhoneNumberError  = nil
        organizationWebsiteUrlError  = nil
        
        let nameResult = OrganizationValidator.validateName(organizationName)
        
        switch nameResult{
        case .failure(let message):
            
            organizationNameError = message
            return false
            
        case .success:
            break
        }
        
        let industryResult = OrganizationValidator.validateIndustry(industry)
        
        switch industryResult{
        case .failure(let message):
            
            industryError = message
            return false
            
        case .success:
            break
        }
        
        let emailResult = OrganizationValidator.validateEmail(organizationEmail)
        
        switch emailResult{
        case .failure(let message):
            
            organizationEmailError = message
            return false
            
        case .success:
            break
        }
        
        let phoneNumberResult = OrganizationValidator.validatePhoneNumber(organizationPhoneNumber)
        
        switch phoneNumberResult{
        case .failure(let message):
            
            organizationPhoneNumberError = message
            return false
            
        case .success:
            break
        }
        
        
        
        let websiteUrlResult = OrganizationValidator.validateWebsiteURL(organizationWebsiteUrl)
        
        switch websiteUrlResult{
        case .failure(let message):
            
            organizationWebsiteUrlError = message
            return false
            
        case .success:
            break
        }
        
        return true
    }

    
    //MARK: Current Step based on user onboarding step
    
    func updateStep(from appViewModel: AppViewModel) {
        guard let step = appViewModel.userSession.user?.onboardingStatus?.stepNumber else { return }
        currentStep = step
    }
}
