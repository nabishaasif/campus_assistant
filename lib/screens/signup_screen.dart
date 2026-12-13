import 'package:flutter/material.dart';

import '../services/campus_firestore_service.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../utils/auth_helpers.dart';
import '../widgets/password_strength_meter.dart';
import 'signin_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final studentIdController = TextEditingController();
  final passwordController = TextEditingController();
  final _campusFirestore = CampusFirestoreService();
  late final Stream<List<Department>> _departmentsStream;

  // true = password hidden (dots), false = visible
  bool hidePassword = true;
  bool _isCreatingAccount = false;
  String? selectedDepartmentCode;

  @override
  void initState() {
    super.initState();
    _departmentsStream = _campusFirestore.watchDepartments();
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    studentIdController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> createAccount() async {
    if (!_formKey.currentState!.validate()) return;
    if (selectedDepartmentCode == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select an available department.')),
      );
      return;
    }

    setState(() => _isCreatingAccount = true);
    try {
      await AuthService().signup(
        name: nameController.text,
        email: emailController.text,
        studentId: normalizeStudentId(studentIdController.text),
        departmentCode: selectedDepartmentCode!,
        password: passwordController.text,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyAuthError(error, signingUp: true))),
      );
    } finally {
      if (mounted) setState(() => _isCreatingAccount = false);
    }
  }

  void goToSignIn() {
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const SigninScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FF),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                // Logo box
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8EDFF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(Icons.school_outlined, color: AppTheme.primary),
                ),
                const SizedBox(height: 12),

                // Titles
                Text(
                  'Campus Assistant',
                  style: AppTheme.paragraph.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Create Account',
                  style: AppTheme.paragraph.copyWith(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),

                // Form card
                _formCard(),
                const SizedBox(height: 24),

                // Sign in link
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Already have an account? ',
                      style: AppTheme.paragraph.copyWith(
                        fontSize: 14,
                        color: Colors.black54,
                      ),
                    ),
                    GestureDetector(
                      onTap: goToSignIn,
                      child: Text(
                        'Sign In',
                        style: AppTheme.paragraph.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // White card holding the four fields and the button
  Widget _formCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: _cardDecoration(),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('Full Name'),
            TextFormField(
              controller: nameController,
              textCapitalization: TextCapitalization.words,
              style: AppTheme.paragraph,
              decoration: _inputDecoration('Enter Name'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter your name' : null,
            ),
            const SizedBox(height: 16),

            _label('Email'),
            TextFormField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              style: AppTheme.paragraph,
              decoration: _inputDecoration('name@email.com'),
              autofillHints: const [AutofillHints.email],
              validator: validateEmail,
            ),
            const SizedBox(height: 16),

            _label('Registration number'),
            TextFormField(
              controller: studentIdController,
              style: AppTheme.paragraph,
              textCapitalization: TextCapitalization.characters,
              decoration: _inputDecoration('FA22-BCS-045'),
              validator: validateStudentId,
            ),
            const SizedBox(height: 16),

            _label('Department'),
            _departmentField(),
            const SizedBox(height: 16),

            _label('Password'),
            TextFormField(
              controller: passwordController,
              obscureText: hidePassword,
              style: AppTheme.paragraph,
              decoration: _inputDecoration('Create a password').copyWith(
                suffixIcon: IconButton(
                  icon: Icon(
                    hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: Colors.black54,
                  ),
                  onPressed: () => setState(() => hidePassword = !hidePassword),
                ),
              ),
              onChanged: (_) => setState(() {}),
              autofillHints: const [AutofillHints.newPassword],
              validator: validateNewPassword,
            ),
            PasswordStrengthMeter(password: passwordController.text),
            const SizedBox(height: 24),

            // Create Account button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isCreatingAccount ? null : createAccount,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
                child: _isCreatingAccount
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Create Account',
                        style: AppTheme.paragraph.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _departmentField() {
    return StreamBuilder<List<Department>>(
      stream: _departmentsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text(
            'Could not load departments: ${snapshot.error}',
            style: const TextStyle(color: Colors.red),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final departments = snapshot.data!;
        if (departments.isEmpty) {
          return const Text('No departments are available yet.');
        }
        final departmentCodes = departments.map(
          (department) => department.code,
        );
        final value = departmentCodes.contains(selectedDepartmentCode)
            ? selectedDepartmentCode
            : null;

        return DropdownButtonFormField<String>(
          key: ValueKey(departmentCodes.join('|')),
          initialValue: value,
          decoration: _inputDecoration('Select your department'),
          items: departments
              .map(
                (department) => DropdownMenuItem(
                  value: department.code,
                  child: Text('${department.name} (${department.code})'),
                ),
              )
              .toList(),
          validator: (code) => code == null ? 'Select your department' : null,
          onChanged: (code) => setState(() => selectedDepartmentCode = code),
        );
      },
    );
  }

  // Small bold label above each field
  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: AppTheme.paragraph.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // Shared look for all text fields (same colors as the dropdown)
  InputDecoration _inputDecoration(String hint) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFC5C8D6)),
    );

    return InputDecoration(
      hintText: hint,
      hintStyle: AppTheme.paragraph.copyWith(color: Colors.black45),
      filled: true,
      fillColor: const Color(0xFFF3F4F9),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: AppTheme.primary, width: 1.5),
      ),
    );
  }

  // Shared white rounded card style
  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
      ],
    );
  }
}
