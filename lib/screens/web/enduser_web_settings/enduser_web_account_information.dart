import 'package:de_glitch/screens/web/enduser_web_settings/enduser_web_settings_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../constants/colors/colors.dart';
import '../../../controllers/auth_controller.dart';
import '../../../model/user_model.dart';
import '../../../services/dg_ui_text.dart';
import '../../../services/profile_photo_service.dart';
import '../../../widgets/deglitch_brand.dart';

class EndUserWebAccountInformation extends StatefulWidget {
  const EndUserWebAccountInformation({super.key});

  @override
  State<EndUserWebAccountInformation> createState() =>
      _EndUserWebAccountInformationState();
}

class _EndUserWebAccountInformationState
    extends State<EndUserWebAccountInformation> {
  late final AuthController _authController;

  final _formKey = GlobalKey<FormState>();

  final TextEditingController _firstName = TextEditingController();
  final TextEditingController _lastName = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _phone = TextEditingController();

  String _country = '';
  String? _loadedProfileId;
  bool _saving = false;
  bool _photoSaving = false;

  static const List<String> _baseCountries = [
    'Sierra Leone',
    'China',
    'United States',
    'United Kingdom',
    'Canada',
    'Australia',
    'Nigeria',
    'Ghana',
    'South Africa',
    'India',
    'France',
    'Germany',
    'Spain',
    'Russia',
    'Japan',
    'South Korea',
    'Brazil',
    'United Arab Emirates',
    'Kenya',
    'Liberia',
    'Singapore',
    'Other',
  ];

  List<String> get _countryOptions {
    final options = <String>{..._baseCountries};

    if (_country.trim().isNotEmpty) {
      options.add(_country.trim());
    }

    return options.toList();
  }

  @override
  void initState() {
    super.initState();

    _authController = Get.find<AuthController>();
    _authController.getUserData();
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _phone.dispose();

    super.dispose();
  }

  void _populateFields(UserModel profile) {
    _loadedProfileId = profile.id;

    _firstName.text = profile.firstName ?? '';
    _lastName.text = profile.lastName ?? '';
    _email.text = profile.email ?? '';
    _phone.text = profile.phone ?? '';

    _country = profile.country ?? '';
  }

  Future<void> _changeProfilePhoto() async {
    if (_photoSaving) return;
    setState(() => _photoSaving = true);
    try {
      final photoUrl = await ProfilePhotoService.instance
          .chooseAndSaveProfilePhoto();
      if (!mounted || photoUrl == null) return;
      webDgShowMessage(context, 'Your profile picture has been updated.');
    } catch (error) {
      if (mounted) {
        final message = error is StateError
            ? error.message
            : 'Could not update your profile picture. Please try again.';
        webDgShowMessage(context, message.toString());
      }
      debugPrint('Profile photo update failed: $error');
    } finally {
      if (mounted) setState(() => _photoSaving = false);
    }
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() => _saving = true);

    try {
      await _authController.updateAccountInformation(
        firstName: _firstName.text,
        lastName: _lastName.text,
        phone: _phone.text,
        country: _country,
      );

      if (!mounted) return;

      webDgShowMessage(context, 'Your account information has been saved.');
    } catch (error) {
      if (mounted) {
        webDgShowMessage(context, 'Could not save account information: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _input(
    String label,
    TextEditingController controller, {
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    bool readOnly = false,
  }) {
    return Container(
      height: 50,
      width: true
          ? double.infinity
          : MediaQuery.of(context).size.width / 1.02,
      color: background,
      child: TextFormField(
        controller: controller,
        readOnly: readOnly,
        keyboardType: keyboardType,
        validator: validator,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          labelText: DgUiText.translate(context, label),
          labelStyle: GoogleFonts.openSans(
            textStyle: TextStyle(
              color: deepBlue,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          prefixIcon: Icon(icon, color: deepBlue, size: 21),
          filled: true,
          fillColor: background,
          focusColor: deepBlue,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: WebDgColors.line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: WebDgColors.line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: WebDgColors.blue, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: DgText(
              label,
              style: const TextStyle(color: WebDgColors.mutedBlue, fontSize: 13),
            ),
          ),
          const Gap(12),
          Flexible(
            child: DgText(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: WebDgColors.deepBlue,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusPage(String message, {bool loading = false}) {
    return WebDgPageScaffold(
      title: DgUiText.translate(context, 'Account Information'),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading)
                const SpinKitChasingDots(
                  color: deglitchNavy,
                  size: 30,
                )
              else
                const Icon(
                  Icons.account_circle_outlined,
                  size: 42,
                  color: WebDgColors.blue,
                ),
              const Gap(16),
              DgText(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: WebDgColors.mutedBlue, height: 1.5),
              ),
              if (!loading) ...[
                const Gap(18),
                FilledButton(
                  onPressed: _authController.getUserData,
                  child: const DgText('Retry'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _accountInitials(String initials) {
    return Container(
      width: 58,
      height: 58,
      color: WebDgColors.paleBlue,
      alignment: Alignment.center,
      child: DgText(
        initials,
        style: const TextStyle(
          color: WebDgColors.blue,
          fontWeight: FontWeight.w800,
          fontSize: 18,
        ),
      ),
    );
  }

  Widget _buildAccountForm(UserModel profile) {
    final fullName = '${profile.firstName ?? ''} ${profile.lastName ?? ''}'
        .trim();

    final initials = fullName.isEmpty
        ? ((profile.username ?? 'D').trim().isEmpty
              ? 'D'
              : (profile.username ?? 'D').trim()[0].toUpperCase())
        : fullName
              .split(RegExp(r'\s+'))
              .take(2)
              .map((part) => part[0].toUpperCase())
              .join();
    final displayName = fullName.isNotEmpty
        ? fullName
        : (profile.username?.trim().isNotEmpty == true
              ? profile.username!.trim()
              : 'DēGlitch account');
    final photo = profile.pic?.trim();

    return WebDgPageScaffold(
      title: DgUiText.translate(context, 'Account Information'),
      child: Form(
        key: _formKey,
        child: ListView(
          children: [
            const Gap(8),

            WebDgPanel(
              child: Row(
                children: [
                  ClipOval(
                    child: photo != null && photo.startsWith('http')
                        ? Image.network(
                            photo,
                            width: 58,
                            height: 58,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                _accountInitials(initials),
                          )
                        : _accountInitials(initials),
                  ),
                  const Gap(13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DgText(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: WebDgColors.deepBlue,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Gap(4),
                        DgText(
                          profile.email ?? 'No email available',
                          style: const TextStyle(
                            color: WebDgColors.mutedBlue,
                            fontSize: 12,
                          ),
                        ),
                        const Gap(2),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _photoSaving
                                ? null
                                : _changeProfilePhoto,
                            style: TextButton.styleFrom(
                              foregroundColor: WebDgColors.blue,
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                            ),
                            icon: _photoSaving
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: SpinKitChasingDots(
                                      color: deglitchNavy,
                                      size: 20,
                                    )
                                  )
                                : const Icon(
                                    Icons.camera_alt_outlined,
                                    size: 16,
                                  ),
                            label: DgText(
                              _photoSaving
                                  ? 'Updating photo…'
                                  : 'Change profile picture',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const WebDgSectionHeading('Personal details'),

            if (true)
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 760 ? 2 : 1;
                  final fieldWidth = columns == 2
                      ? (constraints.maxWidth - 14) / 2
                      : constraints.maxWidth;
                  return Wrap(
                    spacing: 14,
                    runSpacing: 12,
                    children: [
                      SizedBox(
                        width: fieldWidth,
                        child: _input(
                          'First name',
                          _firstName,
                          icon: Icons.person_outline_rounded,
                          validator: (value) => value == null || value.trim().isEmpty
                              ? DgUiText.translate(context, 'Enter your first name.')
                              : null,
                        ),
                      ),
                      SizedBox(
                        width: fieldWidth,
                        child: _input(
                          'Last name',
                          _lastName,
                          icon: Icons.person_outline_rounded,
                          validator: (value) => value == null || value.trim().isEmpty
                              ? DgUiText.translate(context, 'Enter your last name.')
                              : null,
                        ),
                      ),
                      SizedBox(
                        width: fieldWidth,
                        child: _input(
                          'Email address',
                          _email,
                          icon: Icons.mail_outline_rounded,
                          keyboardType: TextInputType.emailAddress,
                          readOnly: true,
                        ),
                      ),
                      SizedBox(
                        width: fieldWidth,
                        child: _input(
                          'Phone number (optional)',
                          _phone,
                          icon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                        ),
                      ),
                    ],
                  );
                },
              )
            else ...[
              _input(
                'First name',
                _firstName,
                icon: Icons.person_outline_rounded,
                validator: (value) => value == null || value.trim().isEmpty
                    ? DgUiText.translate(context, 'Enter your first name.')
                    : null,
              ),
              const Gap(12),
              _input(
                'Last name',
                _lastName,
                icon: Icons.person_outline_rounded,
                validator: (value) => value == null || value.trim().isEmpty
                    ? DgUiText.translate(context, 'Enter your last name.')
                    : null,
              ),
              const Gap(12),
              _input(
                'Email address',
                _email,
                icon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                readOnly: true,
              ),
              const Gap(12),
              _input(
                'Phone number (optional)',
                _phone,
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
              ),
            ],

            const WebDgSectionHeading('Region'),

            Container(
              width: true
                  ? double.infinity
                  : MediaQuery.of(context).size.width / 1.02,
              decoration: BoxDecoration(
                color: background,
                border: Border.all(color: WebDgColors.line),
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: DropdownButtonHideUnderline(
                child: DropdownButtonFormField<String>(
                  initialValue: _country.isEmpty ? null : _country,
                  isExpanded: true,
                  hint: DgText(
                    'Select your country',
                    style: TextStyle(color: deepBlue),
                  ),
                  items: _countryOptions
                      .map(
                        (country) => DropdownMenuItem<String>(
                          value: country,
                          child: DgText(country),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _country = value);
                    }
                  },
                  validator: (value) => value == null || value.trim().isEmpty
                      ? DgUiText.translate(context, 'Please select your country.')
                      : null,
                  decoration: InputDecoration(
                    labelText: DgUiText.translate(context, 'Country'),
                    labelStyle: TextStyle(color: deepBlue),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),

            const WebDgSectionHeading('Account status'),

            WebDgPanel(
              padding: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Column(
                  children: [
                    _detailRow(
                      'Role',
                      DgUiText.accountRoleLabel(
                        context,
                        profile.role ?? 'user',
                      ),
                    ),
                    const Divider(height: 1, color: deepBlue),
                    _detailRow(
                      'Status',
                      DgUiText.accountStatusLabel(
                        context,
                        profile.status ?? 'active',
                      ),
                    ),
                    const Divider(height: 1, color: deepBlue),
                    _detailRow(
                      'Account type',
                      DgUiText.accountTypeLabel(
                        context,
                        profile.accountType ?? 'free',
                      ),
                    ),
                    const Divider(height: 1, color: deepBlue),
                    _detailRow(
                      'Email verified',
                      profile.emailVerified ? 'Yes' : 'No',
                    ),
                  ],
                ),
              ),
            ),

            const WebDgSectionHeading('Sign-in and security'),

            WebDgPanel(
              padding: EdgeInsets.zero,
              child: WebDgSettingsTile(
                icon: Icons.lock_outline_rounded,
                title: DgUiText.translate(context, 'Change password'),
                subtitle: DgUiText.translate(
                  context,
                  'Update your sign-in credentials',
                ),
                onTap: () {
                  final isWebWorkspace = GoRouterState.of(
                    context,
                  ).uri.path.startsWith('/enduser-web/');
                  if (isWebWorkspace) {
                    context.push('/enduser-web/settings/change-password');
                  } else {
                    context.pushNamed('enduser-web-change-password');
                  }
                },
              ),
            ),

            const Gap(18),

            WebDgPrimaryButton(
              label: DgUiText.translate(context, 'Save changes'),
              isLoading: _saving,
              onPressed: _save,
            ),

            const Gap(12),

            const DgText(
              'Your account information is stored securely in your DēGlitch profile.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: WebDgColors.mutedBlue,
                fontSize: 11,
                height: 1.35,
              ),
            ),

            const Gap(16),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (_authController.isUserLoading.value) {
        return _statusPage('Loading your account information…', loading: true);
      }

      final error = _authController.userProfileError.value;

      if (error.isNotEmpty) {
        return _statusPage(error);
      }

      final profile = _authController.myUser.value;

      if (profile.id == null || profile.id!.isEmpty) {
        return _statusPage('Your account profile is not available.');
      }

      if (_loadedProfileId != profile.id) {
        _populateFields(profile);
      }

      return _buildAccountForm(profile);
    });
  }
}
