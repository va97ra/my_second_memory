import 'package:ez_core/ez_core.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';

extension SearchLabels on SearchSection {
  String label(AppStrings strings) => switch (this) {
        SearchSection.feed => strings.feed,
        SearchSection.notes => strings.notes,
        SearchSection.archive => strings.archive,
        SearchSection.finance => strings.finance,
        SearchSection.budgets => strings.budgets,
        SearchSection.shopping => strings.shopping,
        SearchSection.accounts => strings.accounts,
        SearchSection.shifts => strings.shiftSchedules,
      };

  IconData get icon => switch (this) {
        SearchSection.feed => Icons.event_note_rounded,
        SearchSection.notes => Icons.sticky_note_2_outlined,
        SearchSection.archive => Icons.archive_outlined,
        SearchSection.finance => Icons.account_balance_wallet_outlined,
        SearchSection.budgets => Icons.savings_outlined,
        SearchSection.shopping => Icons.shopping_basket_outlined,
        SearchSection.accounts => Icons.vpn_key_outlined,
        SearchSection.shifts => Icons.work_outline_rounded,
      };
}
