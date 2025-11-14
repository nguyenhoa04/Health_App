import 'package:flutter/material.dart';

import 'package:ui_healthapp/core/network/api_exception.dart';
import 'package:ui_healthapp/core/router/app_routes.dart';
import 'package:ui_healthapp/features/auth/auth_dependencies.dart';
import 'package:ui_healthapp/features/auth/domain/usecases/sign_in_usecase.dart';
import 'package:ui_healthapp/features/auth/presentation/widgets/sign_in_widgets.dart';
import 'package:ui_healthapp/features/health/data/health_record_storage.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isLoading = false;
  late final SignInUseCase _signInUseCase;

  @override
  void initState() {
    super.initState();
    _signInUseCase = SignInUseCase(AuthDependencies.buildRepository());
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignIn() async {
    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();
      setState(() {
        _isLoading = true;
      });

      try {
        final user = await _signInUseCase(
          SignInParams(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          ),
        );
        await HealthRecordStorage().initialize(
          userId: user.id,
          forceRefresh: true,
        );

        if (!mounted) return;

        Navigator.pushReplacementNamed(context, AppRoutes.home);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Chào mừng ${user.fullName ?? user.email}!'),
            backgroundColor: Colors.green,
          ),
        );
      } on ApiException catch (error) {
        _showError(error.message);
      } catch (_) {
        _showError('Có lỗi xảy ra, vui lòng thử lại.');
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Sign In',
          style: TextStyle(
            color: Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SignInFormSection(
                          emailController: _emailController,
                          passwordController: _passwordController,
                          isPasswordVisible: _isPasswordVisible,
                          isLoading: _isLoading,
                          onTogglePasswordVisibility: () {
                            setState(() {
                              _isPasswordVisible = !_isPasswordVisible;
                            });
                          },
                          onForgotPassword: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Chức năng quên mật khẩu sẽ được cập nhật sau!',
                                ),
                              ),
                            );
                          },
                          onSubmit: () => _handleSignIn(),
                        ),
                        SignInSocialButtons(
                          onGoogleTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Đăng nhập Google sẽ được tích hợp sau!',
                                ),
                              ),
                            );
                          },
                          onAppleTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Đăng nhập Apple sẽ được tích hợp sau!',
                                ),
                              ),
                            );
                          },
                          onFacebookTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Đăng nhập Facebook sẽ được tích hợp sau!',
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                SignUpPrompt(
                  onTap: () => Navigator.pushNamed(context, AppRoutes.signUp),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
