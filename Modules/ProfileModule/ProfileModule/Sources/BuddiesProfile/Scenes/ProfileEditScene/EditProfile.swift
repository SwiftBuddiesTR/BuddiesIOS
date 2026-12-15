//
//  EditProfile.swift
//  Buddies
//
//  Created by Fatih Özen on 13.01.2025.
//

import SwiftUI
import Design
import Localization

struct EditProfile: View {
    
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme
    @StateObject private var viewModel = ProfileEditViewModel()
    @State private var showAlert = false
    @State private var saved = false
    
    var body: some View {
        Form {
            Section(header: L.profile_section_user_info) {
                TextField(L.$profile_field_full_name.localized, text: $viewModel.fullName)
                    .textContentType(.name)
                
                TextField(L.$profile_field_username.localized, text: $viewModel.username)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)
                
                TextField(L.$textfield_linkedin_url.localized, text: $viewModel.linkedinURL)
                    .keyboardType(.URL)
                    .autocorrectionDisabled(true)
                
                TextField(L.$textfield_github_url.localized, text: $viewModel.githubURL)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
            }
            
            Section {
                Button(action: {
                    Task {
                        saved = await viewModel.saveProfile()
                        showAlert = true
                    }
                }) {
                    L.button_save
                        .frame(maxWidth: .infinity)
                        .font(.system(size: 24, weight: .bold))
                    
                }
                .buttonStyle(.styled(style: .secondary()))
                .disabled(viewModel.username.isEmpty || viewModel.isSaving)
                
            }
            .foregroundStyle(viewModel.username.isEmpty ? .white.opacity(0.9) : .white)
            .listRowBackground(viewModel.username.isEmpty ? Color.gray : Color.orange)
            .background(viewModel.username.isEmpty ? Color.gray : Color.orange)
            
        }
        .task {
            await viewModel.getProfileInfos()
        }
        .navigationBarTitleDisplayMode(.automatic)
        .navigationTitle(L.$profile_title_edit.localized)
        .alert(L.$alert_info_title.localized, isPresented: $showAlert) {
            Button(L.$alert_info_button_ok.localized, role: .cancel) {
                if saved { dismiss() }
            }
        } message: {
            saved ? L.profile_save_success : L.profile_save_failed
        }
    }
}





