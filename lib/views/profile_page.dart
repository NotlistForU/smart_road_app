import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_road_app/controllers/auth_controller.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/repositories/auth_repository.dart';
import 'package:smart_road_app/data/service_locator.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  bool _isUpdatingSharing = false;
  bool _isSyncing = false;

  @override
  Widget build(BuildContext context) {
    final auth = sl<AuthController>();

    // Rebuilda quando o status de autenticação muda
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        return Center(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: auth.isAuthenticated
                  ? _loggedIn(context, auth)
                  : _guest(context),
            ),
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
        const SizedBox(height: 24),
        Card(
          child: SwitchListTile(
            title: const Text('Compartilhar indicadores com a comunidade'),
            subtitle: const Text(
              'Seus abastecimentos e manutenções ajudam nas comparações por versão, sem exibir sua identidade.',
              style: TextStyle(fontSize: 12),
            ),
            secondary: _isUpdatingSharing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.public),
            value: user.communitySharingEnabled,
            onChanged: _isUpdatingSharing
                ? null
                : (value) async {
                    setState(() => _isUpdatingSharing = true);
                    final ok = await auth.toggleCommunitySharing(value);
                    if (!mounted) return;
                    setState(() => _isUpdatingSharing = false);
                    if (!context.mounted) return;

                    ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(
                        SnackBar(
                          duration: const Duration(seconds: 2),
                          content: Text(
                            ok
                                ? (value
                                      ? 'Compartilhamento comunitário ativado.'
                                      : 'Compartilhamento comunitário desativado.')
                                : (auth.errorMessage ??
                                      'Erro ao salvar preferência.'),
                          ),
                          backgroundColor: ok ? Colors.green : Colors.redAccent,
                        ),
                      );
                  },
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            icon: _isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync),
            label: Text(_isSyncing ? 'SINCRONIZANDO...' : 'SINCRONIZAR AGORA'),
            onPressed: _isSyncing
                ? null
                : () async {
                    setState(() => _isSyncing = true);
                    final ok = await auth.syncAll();
                    if (!mounted) return;
                    setState(() => _isSyncing = false);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? 'Sincronização concluída.'
                                : 'Não foi possível conectar ao servidor. Tente novamente.',
                          ),
                          backgroundColor: ok ? Colors.green : Colors.redAccent,
                        ),
                      );
                  },
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.exit_to_app),
            label: const Text('SAIR'),
            onPressed: () async {
              await auth.logout();
            },
          ),
        ),
      ],
    );
  }
}
