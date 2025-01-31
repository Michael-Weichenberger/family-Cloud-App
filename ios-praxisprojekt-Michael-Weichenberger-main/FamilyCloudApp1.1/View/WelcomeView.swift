//
//  WelcomeView.swift
//  FamilyCloudApp1.1
//
//  Created by Kasi Weichenberger on 05.11.24.
//

import SwiftUI

struct WelcomeView: View {
    @EnvironmentObject private var authViewModel: AuthViewModel
    @State private var email = ""
    @State private var password = ""
    @State private var familyCode = ""
    @State private var isNewUser = true
    @State private var showFamilyCodeField = false
    @State private var isAuthenticated = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 1.0, green: 1.0, blue: 0.941)
                    .edgesIgnoringSafeArea(.all)
                
                VStack(spacing: 20) {
                    // App-Logo
                    Image(systemName: "cloud.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 230, height: 230)
                        .foregroundColor(Color(red: 0.78, green: 0.67, blue: 0.67))
                    
                    // App-Name
                    Text("Family Cloud App")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(Color(red: 0.78, green: 0.67, blue: 0.67))
                        .padding(.bottom, 40)
                    
                    // E-Mail-Eingabefeld
                    TextField("E-Mail", text: $email)
                        .keyboardType(.emailAddress)
                        .padding(.horizontal)
                        .padding(.vertical, 10)
                        .background(Color.white)
                        .cornerRadius(10)
                        .shadow(color: .gray.opacity(0.3), radius: 3, x: 0, y: 1)
                    
                    // Passwort-Eingabefeld
                    SecureField("Passwort", text: $password)
                        .padding(.horizontal)
                        .padding(.vertical, 10)
                        .background(Color.white)
                        .cornerRadius(10)
                        .shadow(color: .gray.opacity(0.3), radius: 3, x: 0, y: 1)
                    
                    // Wenn der Nutzer ein neuer Benutzer ist
                    if isNewUser {
                        Button(action: {
                            authViewModel.register(email: email, password: password) { success in
                                if success {
                                    isAuthenticated = true
                                }
                            }
                        }) {
                            Text("Registrieren")
                                .foregroundColor(.white)
                                .padding()
                                .frame(maxWidth: .infinity)
                                .background(Color(red: 0.78, green: 0.67, blue: 0.67))
                                .cornerRadius(10)
                                .shadow(color: Color(red: 0.78, green: 0.67, blue: 0.67).opacity(0.5), radius: 5, x: 0, y: 2)
                        }
                        
                        // Button für Familiencode
                        Button(action: {
                            showFamilyCodeField.toggle()
                        }) {
                            Text("Hast du einen Familiencode? Dann klicke hier")
                                .foregroundColor(Color(red: 0.65, green: 0.19, blue: 0.19))
                                .underline()
                        }
                        
                        // Wenn der Familiencode angezeigt werden soll
                        if showFamilyCodeField {
                            TextField("Familiencode", text: $familyCode)
                                .padding(.horizontal)
                                .padding(.vertical, 10)
                                .background(Color.white)
                                .cornerRadius(10)
                                .shadow(color: .gray.opacity(0.3), radius: 3, x: 0, y: 1)
                            
                            // Button für den Login mit Familiencode
                            Button(action: {
                                authViewModel.loginWithFamilyCode(familyCode: familyCode) { success in
                                    if success {
                                        isAuthenticated = true
                                    }
                                }
                            }) {
                                Text("Als Gast mit Familiencode beitreten")
                                    .foregroundColor(.black)
                                    .padding()
                                    .frame(maxWidth: .infinity)
                                    .background(Color(red: 0.78, green: 0.67, blue: 0.67))
                                    .cornerRadius(10)
                                    .shadow(color: Color(red: 0.78, green: 0.67, blue: 0.67).opacity(0.5), radius: 5, x: 0, y: 2)
                            }
                        }
                    } else {
                        // Anmelden-Button für bestehende Benutzer
                        Button(action: {
                            authViewModel.login(email: email, password: password) { success in
                                if success {
                                    isAuthenticated = true
                                }
                            }
                        }) {
                            Text("Anmelden")
                                .foregroundColor(.black)
                                .padding()
                                .frame(maxWidth: .infinity)
                                .background(Color(red: 0.78, green: 0.67, blue: 0.67))
                                .cornerRadius(10)
                                .shadow(color: Color(red: 0.78, green: 0.67, blue: 0.67).opacity(0.5), radius: 5, x: 0, y: 2)
                        }
                    }
                    
                    // Toggle zwischen "Neuer Benutzer?" und "Bereits ein Konto?"
                    Button(action: {
                        isNewUser.toggle()
                        showFamilyCodeField = false
                    }) {
                        Text(isNewUser ? "Haben Sie bereits ein Konto? Anmelden" : "Neuer Benutzer? Registrieren")
                            .foregroundColor(Color(red: 0.65, green: 0.19, blue: 0.19))
                            .padding()
                    }
                    
                    // Fehlermeldung, falls eine beim Authentifizieren auftritt
                    if let error = authViewModel.errorMessage {
                        Text(error)
                            .foregroundColor(.red)
                            .padding()
                    }

                }
                .padding()
                .background(Color.white)
                .cornerRadius(15)
                .padding()
                .shadow(color: .gray.opacity(0.3), radius: 10, x: 0, y: 5)
            }
            .background(
                NavigationLink(destination: HomeView(), isActive: $isAuthenticated) { EmptyView() }
                    .opacity(0)
            )
        }
        .navigationBarBackButtonHidden(true)
    }
}
#Preview {
    WelcomeView()
}
