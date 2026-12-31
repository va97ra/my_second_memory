import 'package:ez_core/ez_core.dart';
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import 'account_copy_button.dart';
import 'account_field_button.dart';
import 'account_field_icons.dart';
import 'account_sheet_line.dart';
import 'account_text_field.dart';
import 'service_avatar.dart';

/// Лист аккаунта — оборот его карточки: крупно название рядом с буквой, ниже
/// строки входа, а остаток листа разлинован под заметку. Всё, кроме названия,
/// копируется кнопкой в самой строке.
class AccountEditorFields extends StatelessWidget {
  const AccountEditorFields({
    super.key,
    required this.accent,
    required this.service,
    required this.login,
    required this.email,
    required this.password,
    required this.website,
    required this.note,
    required this.showPassword,
    required this.onTogglePassword,
  });

  /// Цвет карточки, которую перевернули.
  final Color accent;
  final TextEditingController service;
  final TextEditingController login;
  final TextEditingController email;
  final TextEditingController password;
  final TextEditingController website;
  final TextEditingController note;
  final bool showPassword;
  final VoidCallback onTogglePassword;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = Theme.of(context).colorScheme;
    final ink = legibleOn(accent, paperColorOf(context));
    Widget mark(IconData icon) => Icon(icon, size: 21, color: ink);
    Widget copy(TextEditingController field, String tooltip, String done) =>
        AccountCopyButton(
          controller: field,
          tooltip: tooltip,
          copiedMessage: done,
        );

    return CustomPaint(
      painter: AccountSheetMargin(accent),
      child: CustomScrollView(
        slivers: [
          SliverList.list(
            children: [
              const SizedBox(height: 10),
              AccountTextField(
                controller: service,
                label: strings.serviceName,
                mark: ValueListenableBuilder(
                  valueListenable: service,
                  builder: (context, value, _) =>
                      ServiceAvatar(name: value.text, color: accent),
                ),
                ink: ink,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w900,
                      height: 1.3,
                    ),
              ),
              AccountTextField(
                controller: login,
                label: strings.login,
                mark: mark(AccountFieldIcons.login),
                ink: ink,
                actions: [
                  copy(login, strings.copyLogin, strings.loginCopied),
                ],
              ),
              AccountTextField(
                controller: email,
                label: strings.email,
                mark: mark(AccountFieldIcons.email),
                ink: ink,
                keyboardType: TextInputType.emailAddress,
                actions: [
                  copy(email, strings.copyEmail, strings.emailCopied),
                ],
              ),
              AccountTextField(
                controller: password,
                label: strings.password,
                mark: mark(AccountFieldIcons.password),
                ink: ink,
                obscureText: !showPassword,
                actions: [
                  AccountFieldButton(
                    icon: showPassword
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    tooltip: strings.password,
                    onPressed: onTogglePassword,
                  ),
                  copy(password, strings.copyPassword, strings.passwordCopied),
                ],
              ),
              AccountTextField(
                controller: website,
                label: strings.website,
                mark: mark(AccountFieldIcons.website),
                ink: ink,
                keyboardType: TextInputType.url,
                actions: [
                  copy(website, strings.copyWebsite, strings.websiteCopied),
                ],
              ),
            ],
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: AccountTextField(
              controller: note,
              label: strings.note,
              mark: mark(AccountFieldIcons.note),
              ink: ink,
              ruled: true,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              actions: [
                copy(note, strings.copyNote, strings.noteCopied),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
