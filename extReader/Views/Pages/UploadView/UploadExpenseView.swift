//
//  UploadExpenseView.swift
//  extReader
//
//  Created by Renato Dias on 17/06/25.
//
import SwiftUI
import UniformTypeIdentifiers

struct UploadExpenseView: View {
    var onSuccess: (ExpenseResponse) -> Void
    @EnvironmentObject var fileSelector: FileSelectionManager
    @State private var showingDocumentPicker = false
    @State private var isLoading = false
    @State private var showAlert = false
    @State private var invalidFileName = ""
    @State private var showErrorAlert = false
    @State private var errorMessage = ""
    private let maxFileCount = 6
    private let maxFileSizeBytes = 1024 * 1024
    
    private var hasFiles: Bool { !fileSelector.selectedFiles.isEmpty }
    private var reachedLimit: Bool { fileSelector.selectedFiles.count >= maxFileCount }

    var body: some View {
        ZStack {
            BackgroundView()
            ScrollView {
                VStack(spacing: 24) {
                    Image("somai-wordmark")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxWidth: 136)
                        .padding(.top, 20)
                        .accessibilityLabel("Somaí")

                    VStack(spacing: 6) {
                        Text("Comprovantes de Despesa")
                            .font(.system(.title2, design: .rounded).weight(.bold))
                            .multilineTextAlignment(.center)
                        Text("Envie a fatura ou o extrato em PDF e veja para onde foi seu dinheiro.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    // Selected Files List
                    if hasFiles {
                        SelectedFilesView(selectedFiles: $fileSelector.selectedFiles)
                    } else {
                        NoFilesView()
                            .onTapGesture {
                                showingDocumentPicker = true
                            }
                            .accessibilityAddTraits(.isButton)
                    }

                    // Actions
                    VStack(spacing: 10) {
                        if hasFiles {
                            Button {
                                Task {
                                    await sendFiles(files: fileSelector.selectedFiles) { invalid in
                                        invalidFileName = invalid.lastPathComponent
                                        showAlert = true
                                    }
                                }
                            } label: {
                                Label("Analisar", systemImage: "sparkles")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(UploadButtonStyle(prominent: true))
                            .disabled(isLoading)
                        }

                        Button {
                            showingDocumentPicker = true
                        } label: {
                            Label(hasFiles ? "Adicionar arquivos" : "Escolha arquivos", systemImage: "plus")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(UploadButtonStyle(prominent: !hasFiles))
                        .disabled(reachedLimit || isLoading)

                        if reachedLimit {
                            Text("Máximo de \(maxFileCount) arquivos por envio.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .alert("Arquivo Inválido", isPresented: $showAlert) {
                        Button("OK", role: .cancel) {}
                    } message: {
                        Text("'\(invalidFileName)' não é um PDF. Apenas arquivos PDF são permitidos.")
                    }

                    Label("Lemos só o arquivo. Nada de conexão com o seu banco.", systemImage: "lock.fill")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(SomaiSurface(radius: 18))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .sheet(isPresented: $showingDocumentPicker) {
                DocumentPicker(
                    selectedFiles: $fileSelector.selectedFiles,
                    maxFileCount: maxFileCount
                )
            }

            if isLoading {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()
                VStack(spacing: 12) {
                    ProgressView()
                        .controlSize(.large)
                        .tint(.white)
                    Text("Analisando…")
                        .font(.subheadline.weight(.medium))
                }
                .padding(24)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
        .alert("Erro", isPresented: $showErrorAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage)
        }
    }

    func sendFiles(files: [URL], onInvalid: (_ invalidFile: URL) -> Void) async {
        for file in files {
            if file.pathExtension.lowercased() != "pdf" {
                onInvalid(file)
                return
            }
        }
        for file in files {
            if let size = try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize,
               size > maxFileSizeBytes {
                errorMessage = "'\(file.lastPathComponent)' excede o limite de 1 MB."
                showErrorAlert = true
                return
            }
        }
        isLoading = true
        do {
            let res = try await ExpenseService.shared.processFiles(files)
            onSuccess(res)
            fileSelector.selectedFiles.removeAll()
        } catch {
            errorMessage = error.localizedDescription
            showErrorAlert = true
        }
        isLoading = false
    }
    
}

struct DocumentPicker: UIViewControllerRepresentable {
    @Binding var selectedFiles: [URL]
    let maxFileCount: Int
    
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [UTType.pdf])
        picker.allowsMultipleSelection = true
        picker.delegate = context.coordinator
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let parent: DocumentPicker
        
        init(_ parent: DocumentPicker) {
            self.parent = parent
        }
        
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            // Calculate how many more files we can add
            let remainingSlots = parent.maxFileCount - parent.selectedFiles.count
            let urlsToAdd = Array(urls.prefix(remainingSlots))
            
            // Filter out duplicates
            let newUrls = urlsToAdd.filter { newUrl in
                !parent.selectedFiles.contains { existingUrl in
                    existingUrl.lastPathComponent == newUrl.lastPathComponent
                }
            }
            
            parent.selectedFiles.append(contentsOf: newUrls)
        }
    }
}

/// Full-width button for the upload screen. Prominent: lit brand-green glass with a
/// soft glow. Otherwise: the neutral glass card surface.
struct UploadButtonStyle: ButtonStyle {
    var prominent: Bool
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        configuration.label
            .font(.headline)
            .foregroundStyle(prominent ? Color.black : Color.primary)
            .padding(.vertical, 16)
            .background {
                if prominent {
                    shape
                        .fill(LinearGradient(colors: [ReportStyle.brand.mix(with: .white, by: 0.22), ReportStyle.brand.mix(with: .black, by: 0.12)],
                                             startPoint: .top, endPoint: .bottom))
                        .overlay(shape.strokeBorder(
                            LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.05)], startPoint: .top, endPoint: .bottom),
                            lineWidth: 1))
                        .shadow(color: ReportStyle.brand.opacity(isEnabled ? 0.35 : 0), radius: 16, y: 6)
                } else {
                    SomaiSurface(radius: 16)
                }
            }
            .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.4)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}
