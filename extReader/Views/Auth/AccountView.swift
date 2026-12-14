//
//  AccountView.swift
//  extReader
//
//  Created by Renato Dias on 26/03/26.
//

import SwiftUI

struct AccountView: View {
    @EnvironmentObject var auth: AuthService
    @State private var showDeleteConfirmation = false

    var body: some View {
        ZStack {
            BackgroundView()

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    profileCard
                        .padding(.top, 16)

                    section("Privacidade") {
                        legalLink(title: "Política de Privacidade", symbol: "hand.raised.fill", color: .blue, url: AppConfig.privacyPolicyURL)
                        rowDivider
                        legalLink(title: "Termos de Uso", symbol: "doc.text.fill", color: .gray, url: AppConfig.termsOfUseURL)
                    }

                    section("Sessão") {
                        actionRow(title: "Sair", symbol: "rectangle.portrait.and.arrow.right", color: .gray, tint: .primary) {
                            Task { await auth.signOut() }
                        }
                        .disabled(auth.isDeletingAccount || auth.isLoading)
                        rowDivider
                        actionRow(
                            title: auth.isDeletingAccount ? "Excluindo..." : "Excluir conta",
                            symbol: "trash.fill",
                            color: .red,
                            tint: .red,
                            isLoading: auth.isDeletingAccount
                        ) {
                            showDeleteConfirmation = true
                        }
                        .disabled(auth.isDeletingAccount || auth.isLoading)
                    }

                    if auth.deletionRequiresRecentSignIn {
                        Button {
                            Task { await auth.reauthenticateForAccountDeletion() }
                        } label: {
                            HStack(spacing: 8) {
                                if auth.isLoading {
                                    ProgressView().tint(.black)
                                }
                                Text("Confirmar identidade")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(UploadButtonStyle(prominent: true))
                        .disabled(auth.isDeletingAccount || auth.isLoading)
                    }

                    if let notice = auth.accountDeletionNotice {
                        Text(notice)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                            .multilineTextAlignment(.center)
                    }

                    if let error = auth.errorMessage {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .navigationTitle("Conta")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Excluir conta?", isPresented: $showDeleteConfirmation) {
            Button("Excluir conta", role: .destructive) {
                Task { await auth.deleteAccount() }
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Sua conta, seus extratos e demais dados serão apagados de forma permanente. Esta ação não pode ser desfeita.")
        }
    }

    // MARK: - Pieces

    private var rowDivider: some View {
        Divider().overlay(Color.white.opacity(0.04)).padding(.leading, 14 + 30 + 12)
    }

    /// A titled group of rows on one glass card, like the lists on the other tabs.
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)
            VStack(spacing: 0) { content() }
                .clipShape(RoundedRectangle(cornerRadius: ReportStyle.cardRadius, style: .continuous))
                .reportCard()
        }
    }

    private func rowLabel(title: String, symbol: String, color: Color, tint: Color, trailing: String?, isLoading: Bool = false) -> some View {
        HStack(spacing: 12) {
            if isLoading {
                ProgressView().tint(tint).frame(width: 30, height: 30)
            } else {
                GlossyTile(symbol: symbol, color: color, size: 30)
            }
            Text(title)
                .font(.body.weight(.medium))
                .foregroundStyle(tint)
            Spacer()
            if let trailing {
                Image(systemName: trailing)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .contentShape(Rectangle())
    }

    private func actionRow(title: String, symbol: String, color: Color, tint: Color, isLoading: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            rowLabel(title: title, symbol: symbol, color: color, tint: tint, trailing: nil, isLoading: isLoading)
        }
        .buttonStyle(AccountRowStyle())
    }

    private func legalLink(title: String, symbol: String, color: Color, url: URL) -> some View {
        Link(destination: url) {
            rowLabel(title: title, symbol: symbol, color: color, tint: .primary, trailing: "arrow.up.right")
        }
        .buttonStyle(AccountRowStyle())
    }

    /// Avatar with a lit ring, name and email on a glass card.
    private var profileCard: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [.white.opacity(0.14), .white.opacity(0.04)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 84, height: 84)

                if let picture = auth.user?.picture,
                   let url = URL(string: picture) {
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .scaledToFill()
                    } placeholder: {
                        ProgressView()
                    }
                    .frame(width: 76, height: 76)
                    .clipShape(Circle())
                } else {
                    Image(systemName: "person.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(.secondary)
                }
            }
            .overlay(
                Circle().strokeBorder(
                    LinearGradient(colors: [.white.opacity(0.5), .white.opacity(0.05)], startPoint: .top, endPoint: .bottom),
                    lineWidth: 1
                )
            )
            .shadow(color: .black.opacity(0.4), radius: 10, y: 6)

            VStack(spacing: 3) {
                Text(auth.user?.name ?? "Conta")
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundStyle(.primary)

                if let email = auth.user?.email {
                    Text(email)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 24)
        .frame(maxWidth: .infinity)
        .reportCard()
    }
}

/// Row highlight while pressed, without changing the row's layout.
private struct AccountRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? Color.white.opacity(0.06) : .clear)
    }
}

#Preview {
    NavigationStack {
        AccountView()
            .environmentObject(AuthService.shared)
            .environment(\.colorScheme, .dark)
    }
}
