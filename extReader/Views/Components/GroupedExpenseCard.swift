//
//  GroupedExpenseCard.swift
//  extReader
//
//  Created by Renato Dias on 26/11/25.
//

import SwiftUI

/// Row used in "Maiores Despesas"; same layout as the full list so both screens match.
struct GroupedExpenseCard: View {
    let expense: GroupedExpense

    var body: some View {
        GroupedExpenseListItemView(expense: expense)
    }
}
