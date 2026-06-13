import 'package:flutter/material.dart';
import 'package:smart_road_app/core/theme/app_theme.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Saudação
          const Text(
            "Olá, Motorista! 👋",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppTheme.textLight,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Pronto para dominar as ruas?",
            style: TextStyle(color: Colors.grey, fontSize: 16),
          ),
          const SizedBox(height: 24),

          // 2. Card de Resumo (Painel do Carro)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24.0),
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppTheme.accentPrimary.withOpacity(0.3),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.account_balance_wallet,
                      color: AppTheme.accentPrimary,
                    ),
                    SizedBox(width: 8),
                    Text(
                      "Gasto Mensal",
                      style: TextStyle(color: Colors.grey, fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  "R\$ 0,00",
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textLight,
                  ),
                ),
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: 0.3, // Exemplo estático por enquanto
                  backgroundColor: AppTheme.backgroundDark,
                  color: AppTheme.accentPrimary,
                  borderRadius: BorderRadius.circular(8),
                  minHeight: 8,
                ),
                const SizedBox(height: 8),
                const Text(
                  "30% do seu limite definido",
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // 3. Ações Rápidas (Grade)
          const Text(
            "Ações Rápidas",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.textLight,
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap:
                true, // Importante dentro de um ScrollView para não dar erro
            physics:
                const NeverScrollableScrollPhysics(), // O ScrollView já faz a rolagem
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.2,
            children: [
              _buildActionCard(
                context,
                Icons.local_gas_station,
                "Abastecer",
                Colors.blueAccent,
              ),
              // _buildActionCard(
              //   context,
              //   Icons.build,
              //   "Manutenção",
              //   Colors.orangeAccent,
              // ),
              // _buildActionCard(
              //   context,
              //   Icons.map,
              //   "Nova Viagem",
              //   Colors.greenAccent,
              // ),
              _buildActionCard(
                context,
                Icons.directions_car,
                "Meus Veículos",
                Colors.purpleAccent,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Componente reutilizável para os botões quadrados
  Widget _buildActionCard(
    BuildContext context,
    IconData icon,
    String title,
    Color iconColor,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            print("Clicou em \$title");
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 40, color: iconColor),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: const TextStyle(
                    color: AppTheme.textLight,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
