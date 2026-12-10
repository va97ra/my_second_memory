import 'app_strings.dart';

extension FinanceReceiptStrings on AppStrings {
  String get financeReceiptButton => isRu ? 'По чеку' : 'Scan receipt';
  String get financeReceiptCategory => isRu ? 'Кассовый чек' : 'Receipt';
  String get financeReceiptUnreadable => isRu
      ? 'QR-код покупки не прочитан. Снимите его крупнее и без бликов.'
      : 'Purchase receipt QR not read. Try a close-up without glare.';
  String get financeReceiptPhotoFailed => isRu
      ? 'Не удалось открыть снимок. Попробуйте ещё раз.'
      : 'Could not open the photo. Please try again.';
  String get financeReceiptSaveFailed => isRu
      ? 'Не удалось сохранить расход. Попробуйте ещё раз.'
      : 'Could not save the expense. Please try again.';
  String get financeReceiptCurrencyFailed => isRu
      ? 'Чек в расходах. Не удалось запомнить выбор валюты.'
      : 'The receipt is in expenses. The currency preference could not be saved.';
  String financeReceiptSaved(String amount) =>
      isRu ? 'Добавлен расход $amount' : 'Added expense of $amount';
  String get financeReceiptInShopping => isRu
      ? 'Этот чек уже учтён в закупке'
      : 'This receipt is already counted in a shopping trip';
  String financeReceiptDuplicate(String amount) => isRu
      ? 'Этот чек уже в расходах ($amount)'
      : 'This receipt is already in expenses ($amount)';
}
