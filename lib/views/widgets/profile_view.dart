import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_road_app/controllers/auth_controller.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/repositories/auth_repository.dart';
import 'package:smart_road_app/data/service_locator.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = sl<AuthController>();

    // Rebuilda quando o status de autenticação muda
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: auth.isAuthenticated
                ? _loggedIn(context, auth)
                : _guest(context),
          ),
        );
      },
    );
  }

  Widget _guest(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.account_circle, size: 96, color: Colors.grey),
        const SizedBox(height: 16),
        const Text(
          'Modo visitante',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Entre ou crie uma conta para salvar seus veículos e abastecimentos na nuvem. '
          'Seus dados atuais serão mantidos.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: () => context.push('/login'),
            child: const Text('ENTRAR'),
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => context.push('/register'),
          child: const Text(
            'Criar conta',
            style: TextStyle(color: AppTheme.accentPrimary),
          ),
        ),
      ],
    );
  }

  Widget _loggedIn(BuildContext context, AuthController auth) {
    final user = sl<AuthRepository>().user;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.account_circle,
          size: 96,
          color: AppTheme.accentPrimary,
        ),
        const SizedBox(height: 16),
        Text(
          user.name,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        Text(user.email, style: const TextStyle(color: Colors.grey)),
        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.exit_to_app),
            label: const Text('SAIR'),
            onPressed: () async {
              await auth.logout();
              // Fica no app como visitante, sem ir para o login
            },
          ),
        ),
      ],
    );
  }
}
