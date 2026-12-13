//
//  ContentView.swift
//  extReader
//
//  Created by Renato Dias on 25/05/25.
//

import SwiftUI
import UIKit

struct HomeView: View {
    @State private var expenses: ExpenseResponse? = nil
    @State private var goToDetails = false
    @SceneStorage("selectedTab") private var selectedTab = 1
    /// Keeps the open report editable (change category, delete, add) across the report screens.
    @StateObject private var reportState = ExpenseReportState()

    private func openReport(_ result: ExpenseResponse) {
        expenses = result
        goToDetails = true
    }

    var body: some View {
        NavigationStack{
            ZStack {
                Color(red: 0/255, green: 8/255, blue: 4/255)
                    .ignoresSafeArea()
                VStack {

                    TabView(selection: $selectedTab) {
                        UploadExpenseView(onSuccess: openReport)
                            .environment(\.colorScheme, .dark)
                            .tabItem {
                                Label("Enviar", systemImage: "house")
                            }
                            .tag(1)
                        HistoryView(onSuccess: openReport)
                            .environment(\.colorScheme, .dark)
                            .tabItem {
                                Label("Histórico", systemImage: "clock")
                            }
                            .tag(2)
                        AccountView()
                            .environment(\.colorScheme, .dark)
                            .tabItem {
                                Label("Conta", systemImage: "person.circle")
                            }
                            .tag(3)
                    }.navigationDestination(isPresented: $goToDetails) {
                        if let expenses = expenses {
                            ExpenseReportViewTabs(report: expenses)
                        } else {
                            Text("No data") // fallback
                        }
                    }
                }
            }
        }
        .environmentObject(reportState)
    }
}

#Preview {
    HomeView()
}
