import 'package:flutter/material.dart';

import 'package:ui_healthapp/core/router/app_routes.dart';
import 'package:ui_healthapp/features/auth/presentation/widgets/sign_in_widgets.dart';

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

  // Tài khoản demo như yêu cầu
  static const String demoEmail = 'hung123@gmail.com';
  static const String demoPassword = '123456';

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Hàm xử lý đăng nhập demo
  Future<void> _handleSignIn() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      // Giả lập thời gian xử lý đăng nhập
      await Future.delayed(const Duration(seconds: 2));

      // Kiểm tra tài khoản demo
      if (_emailController.text == demoEmail && 
          _passwordController.text == demoPassword) {
        // Đăng nhập thành công - chuyển về home và xóa stack
        if (mounted) {
          Navigator.pushReplacementNamed(context, AppRoutes.home);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Đăng nhập thành công!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        // Đăng nhập thất bại
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Email hoặc mật khẩu không đúng!'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }

      setState(() {
        _isLoading = false;
      });
    }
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
                          onSubmit: _handleSignIn,
                        ),
                        SignInSocialButtons(
                          onGoogleTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('Đăng nhập Google sẽ được tích hợp sau!'),
                              ),
                            );
                          },
                          onAppleTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('Đăng nhập Apple sẽ được tích hợp sau!'),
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
                const SizedBox(height: 16),
                const DemoAccountInfoBox(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
