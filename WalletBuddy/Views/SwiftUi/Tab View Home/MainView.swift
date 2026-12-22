//
//  MainView.swift
//  WalletBuddy
//
//  Created by Hector Lliguichuzca on 7/18/25.
//

import SwiftUI


enum MainTab{
    case home
    case messages
    case profile
}
struct MainView: View {
    
    
    @State private var selectedTab: MainTab = .home
    
    private var navigationBarTitle: String {
        switch selectedTab {
        case .home:
            return organization?.name ?? "Determit"

        case .messages:
            return "Notifications"

        case .profile:
            return "Profile"
        }
    }
    
    //Global Access
    @EnvironmentObject var appViewModel: AppViewModel
    @EnvironmentObject var navigationRouter: NavigationRouter
    @EnvironmentObject var networkMonitor: NetworkMonitor
    private var organization: Organization? {
        appViewModel.userSession.user?.organization
    }
    var body: some View {
        
        TabView(selection: $selectedTab){
           HomeTabView()
                .tag(MainTab.home)
                .tabItem{
                    Label("Home", systemImage: "house.fill")
                }
            
            NotificationsView()
                .tag(MainTab.messages)
                .tabItem{
                    Label("Notifications", systemImage: "bell.fill")
                }
            
            
            ProfileView()
                .tag(MainTab.profile)
                .tabItem{
                    Label("Profile", systemImage: "person.fill")
                }
            
            
            
        }
//        .navigationTitle(navigationBarTitle)
//        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(
            Color(uiColor: .systemGroupedBackground),
            for: .navigationBar
        )
        .toolbarBackground(.automatic, for: .navigationBar)
        .toolbar {
        
                
            if selectedTab == .home {
                  ToolbarItem(placement: .topBarLeading) {
                      HStack(spacing: 10) {
                          organizationLogo
                              .accessibilityHidden(true)

                          Text(organization?.name ?? "Determit")
                              .font(.headline)
                              .foregroundStyle(.primary)
                              .lineLimit(1)
                              .minimumScaleFactor(0.8)
                      }
                      .accessibilityElement(children: .combine)
                      .accessibilityLabel(
                          organization?.name ?? "Determit"
                      )
                  }

                    
                    ToolbarItem(placement: .topBarTrailing) {
                        NavigationLink {
                            MessagesView()
                        } label: {
                            Image(systemName: "ellipsis.message.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.primary)
                                .frame(width: 36, height: 36)
                                .background(
                                        Color(uiColor: .systemBackground),
                                        in: Circle()
                                    )
                                .shadow(
                                     color: .black.opacity(0.12),
                                     radius: 2,
                                     x: 0,
                                     y: 1
                                 )
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Messages")
                    }
            }else{
                ToolbarItem(placement: .principal) {
                          Text(navigationBarTitle)
                              .font(.headline)
                              .foregroundStyle(.primary)
                      }
            }
        }

    }
    
    //MARK: - Organization loGO

    @ViewBuilder
    private var organizationLogo: some View {
        if let logoKey = organization?.logoKey,
           let logoURL = URL(string: logoKey) {

            AsyncImage(url: logoURL) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()

                case .failure:
                    defaultLogo

                case .empty:
                    ProgressView()

                @unknown default:
                    defaultLogo
                }
            }
            .frame(width: 36, height: 36)
            .background(Color.white)
            .clipShape(Circle())

        } else {
            defaultLogo
                .frame(width: 36, height: 36)
                .clipShape(Circle())
        }
    }

    private var defaultLogo: some View {
        Image("logo")
            .resizable()
            .scaledToFill()
    }

    
    
    
}
