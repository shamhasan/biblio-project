import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_preferences.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../books/data/datasources/gas_book_datasource.dart';
import '../../../books/presentation/providers/books_provider.dart';
import '../providers/settings_provider.dart';

/// Halaman konfigurasi endpoint Google Apps Script (`/setup`) untuk BYO-Backend.
class GasSetupPage extends ConsumerStatefulWidget {
  const GasSetupPage({
    super.key,
    this.isEditMode = false,
  });

  final bool isEditMode;

  @override
  ConsumerState<GasSetupPage> createState() => _GasSetupPageState();
}

class _GasSetupPageState extends ConsumerState<GasSetupPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _urlController;
  String? _nameError;
  String? _urlError;
  bool _isTesting = false;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(appPreferencesProvider);
    _nameController = TextEditingController(text: prefs.readUserName());
    _urlController = TextEditingController(text: prefs.readEndpoint());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isNotEmpty) {
      setState(() {
        _urlController.text = text;
        _urlError = null;
      });
    }
  }

  Future<void> _testAndSave() async {
    final name = _nameController.text.trim();
    final url = _urlController.text.trim();

    String? nextNameError;
    String? nextUrlError;

    if (name.isEmpty) {
      nextNameError = 'Nama sapaan wajib diisi.';
    }
    if (!AppPreferences.isValidGasEndpoint(url)) {
      nextUrlError =
          'Format URL harus: https://script.google.com/macros/s/.../exec';
    }

    if (nextNameError != null || nextUrlError != null) {
      setState(() {
        _nameError = nextNameError;
        _urlError = nextUrlError;
      });
      return;
    }

    setState(() {
      _nameError = null;
      _urlError = null;
      _isTesting = true;
    });

    try {
      final dataSource = GasBookDataSource(
        dio: Dio(),
        getGasUrl: () => url,
      );
      await dataSource.pingEndpoint(url);
      final prefs = ref.read(appPreferencesProvider);
      await prefs.saveEndpoint(url);
      await prefs.saveUserName(_nameController.text);
      ref.invalidate(booksProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Koneksi berhasil! Endpoint Google Apps Script disimpan.'),
          ),
        );
      context.go(AppRoutes.home);
    } catch (error) {
      if (!mounted) return;
      final message = error is AppException
          ? error.message
          : 'Gagal terhubung ke endpoint. Periksa URL dan izin deployment GAS.';
      setState(() {
        _urlError = message;
      });
    } finally {
      if (mounted) {
        setState(() => _isTesting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTokens.space24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (widget.isEditMode) ...<Widget>[
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    key: const Key('gas_setup_back_button'),
                    onPressed: _isTesting ? null : () => context.pop(),
                    icon: const Icon(Icons.arrow_back_outlined),
                  ),
                ),
                const SizedBox(height: AppTokens.space8),
              ] else
                const SizedBox(height: AppTokens.space24),

              Icon(
                Icons.cloud_sync_outlined,
                size: 48,
                color: palette.primary,
              ),
              const SizedBox(height: AppTokens.space12),
              Text(
                widget.isEditMode
                    ? 'Ganti Endpoint Backend'
                    : 'Hubungkan Google Sheets',
                textAlign: TextAlign.center,
                style: textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppTokens.space8),
              Text(
                'Masukkan URL Web App Google Apps Script (/exec) milikmu sendiri untuk menyimpan koleksi buku secara mandiri.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: palette.textMuted,
                ),
              ),
              const SizedBox(height: AppTokens.space24),

              Container(
                padding: const EdgeInsets.all(AppTokens.space16),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                  border: Border.all(color: palette.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      'Nama Sapaan *',
                      style: textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppTokens.space8),
                    TextField(
                      key: const Key('gas_setup_name_input'),
                      controller: _nameController,
                      readOnly: _isTesting,
                      keyboardType: TextInputType.name,
                      textCapitalization: TextCapitalization.words,
                      style: textTheme.bodyMedium,
                      decoration: InputDecoration(
                        hintText: 'Contoh: Sham',
                        errorText: _nameError,
                      ),
                      onChanged: (_) {
                        if (_nameError != null) {
                          setState(() => _nameError = null);
                        }
                      },
                    ),
                    const SizedBox(height: AppTokens.space16),
                    Text(
                      'URL Web App Google Apps Script',
                      style: textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppTokens.space8),
                    TextField(
                      key: const Key('gas_setup_url_input'),
                      controller: _urlController,
                      readOnly: _isTesting,
                      keyboardType: TextInputType.url,
                      maxLines: 2,
                      minLines: 1,
                      style: textTheme.bodyMedium,
                      decoration: InputDecoration(
                        hintText:
                            'Contoh: https://script.google.com/macros/s/.../exec',
                        errorText: _urlError,
                        suffixIcon: IconButton(
                          key: const Key('gas_setup_paste_button'),
                          tooltip: 'Tempel dari Clipboard',
                          onPressed: _isTesting ? null : _pasteFromClipboard,
                          icon: const Icon(Icons.content_paste_outlined),
                        ),
                      ),
                      onChanged: (_) {
                        if (_urlError != null) {
                          setState(() => _urlError = null);
                        }
                      },
                    ),
                    const SizedBox(height: AppTokens.space16),
                    ElevatedButton.icon(
                      key: const Key('gas_setup_save_button'),
                      onPressed: _isTesting ? null : _testAndSave,
                      icon: _isTesting
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: palette.onPrimary,
                              ),
                            )
                          : const Icon(Icons.check_circle_outline, size: 18),
                      label: Text(
                        _isTesting
                            ? 'Menguji Koneksi...'
                            : 'Uji Koneksi & Simpan',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
