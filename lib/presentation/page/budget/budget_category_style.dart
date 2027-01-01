import 'package:flutter/material.dart';
import 'package:sedae_budget/entity/budget/budget_category.dart';
import 'package:sedae_budget/theme/theme.dart';

extension BudgetCategoryStyleX on BudgetCategory {
  Color get color => switch (this) {
    BudgetCategory.groceries => Palette.primaryNormal,
    BudgetCategory.diningOut => const Color(0xFFE6E1D8),
    BudgetCategory.cafe => const Color(0xFFB8B0A8),
    BudgetCategory.drinks => const Color(0xFFA29A92),
    BudgetCategory.shopping => const Color(0xFFB8B0A8),
    BudgetCategory.beauty => const Color(0xFFCFC8BF),
    BudgetCategory.household => const Color(0xFFCFC8BF),
    BudgetCategory.housing => const Color(0xFF8C857D),
    BudgetCategory.communication => const Color(0xFFB8B0A8),
    BudgetCategory.transport => const Color(0xFFA29A92),
    BudgetCategory.car => const Color(0xFF8C857D),
    BudgetCategory.health => const Color(0xFFDCD5CC),
    BudgetCategory.education => const Color(0xFFCFC8BF),
    BudgetCategory.recreation => const Color(0xFF8C857D),
    BudgetCategory.travel => const Color(0xFFA29A92),
    BudgetCategory.pet => const Color(0xFFE6E1D8),
    BudgetCategory.gifts => const Color(0xFFDCD5CC),
    BudgetCategory.finance => const Color(0xFFB8B0A8),
    BudgetCategory.etc => const Color(0xFFDCD5CC),
  };
}
