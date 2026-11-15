import 'dart:async';
import 'package:flutter/material.dart';
import 'package:smart_road_app/core/app_theme.dart';
import 'package:smart_road_app/data/services/maintenance_catalog_api_service.dart';

class MaintenanceItemsSelectorSheet extends StatefulWidget {
  final MaintenanceCatalogApiService catalogService;
  final Set<int> alreadyAddedItemIds;

  const MaintenanceItemsSelectorSheet({
    super.key,
    required this.catalogService,
    this.alreadyAddedItemIds = const {},
  });

  static Future<List<CatalogMaintenanceItem>?> show(
    BuildContext context, {
    required MaintenanceCatalogApiService catalogService,
    Set<int> alreadyAddedItemIds = const {},
  }) {
    return showModalBottomSheet<List<CatalogMaintenanceItem>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.backgroundDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.88,
        child: MaintenanceItemsSelectorSheet(
          catalogService: catalogService,
          alreadyAddedItemIds: alreadyAddedItemIds,
        ),
      ),
    );
  }

  @override
  State<MaintenanceItemsSelectorSheet> createState() =>
      _MaintenanceItemsSelectorSheetState();
}

class _MaintenanceItemsSelectorSheetState
    extends State<MaintenanceItemsSelectorSheet> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  List<CatalogMaintenanceCategory> _categories = [];
  List<CatalogMaintenanceItem> _displayedItems = [];
  final Map<int, CatalogMaintenanceItem> _selectedById = {};

  final Set<int> _selectedCategoryIds = {}; // vazio = "Todos"
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _initCatalog();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initCatalog() async {
    try {
      final categories = await widget.catalogService.getCategories();
      final allItems = await widget.catalogService.getAllItems();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _displayedItems = allItems;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      AppTheme.showSnack(
        context,
        'Erro ao carregar catálogo: $e',
        isError: true,
      );
    }
  }

  Future<void> _refreshDisplayedItems() async {
    setState(() => _isLoading = true);
    try {
      List<CatalogMaintenanceItem> items;
      if (_searchQuery.trim().isNotEmpty) {
        // Busca na API para aproveitar a tabela de aliases (sinônimos)
        items = await widget.catalogService.searchItems(_searchQuery.trim());
      } else {
        // Como o getAllItems() já usa cache em memória, é instantâneo!
        items = await widget.catalogService.getAllItems();
      }
      if (_selectedCategoryIds.isNotEmpty) {
        items = items
            .where((i) => _selectedCategoryIds.contains(i.categoryId))
            .toList();
      }
      if (!mounted) return;
      setState(() {
        _displayedItems = items;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _onSearchChanged(String value) {
    _searchQuery = value;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), () {
      _refreshDisplayedItems();
    });
  }

  void _onCategoryChipSelected(int? categoryId) {
    setState(() {
      if (categoryId == null) {
        // Clicou em "Todos": limpa os filtros de categoria
        _selectedCategoryIds.clear();
      } else if (_selectedCategoryIds.contains(categoryId)) {
        // Clicou em uma categoria já marcada: remove apenas ela
        _selectedCategoryIds.remove(categoryId);
      } else {
        // Clicou em uma nova categoria: adiciona ao filtro
        _selectedCategoryIds.add(categoryId);
      }
    });
    _refreshDisplayedItems();
  }

  void _toggleItem(CatalogMaintenanceItem item) {
    setState(() {
      if (_selectedById.containsKey(item.id)) {
        _selectedById.remove(item.id);
      } else {
        _selectedById[item.id] = item;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedCount = _selectedById.length;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle superior + Título
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Selecionar Componentes',
                    style: TextStyle(
                      color: AppTheme.textLight,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Campo de Busca (Nome ou Alias)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                style: const TextStyle(color: AppTheme.textLight),
                decoration: InputDecoration(
                  hintText: 'Buscar peça ou serviço (ex: óleo, parachoque)...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, color: Colors.grey),
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                          },
                        )
                      : null,
                ),
              ),
            ),

            // Chips de Filtro por Categoria (Todos + Categorias)
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: const Text('Todos'),
                      selected: _selectedCategoryIds.isEmpty,
                      showCheckmark: false,
                      selectedColor: AppTheme.accentPrimary,
                      backgroundColor: AppTheme.surfaceDark,
                      labelStyle: TextStyle(
                        color: _selectedCategoryIds.isEmpty
                            ? Colors.white
                            : AppTheme.textLight,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => _onCategoryChipSelected(null),
                    ),
                  ),
                  ..._categories.map((cat) {
                    final isCatSelected = _selectedCategoryIds.contains(cat.id);
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(cat.name),
                        selected: isCatSelected,
                        checkmarkColor: Colors.white,
                        selectedColor: AppTheme.accentPrimary,
                        backgroundColor: AppTheme.surfaceDark,
                        labelStyle: TextStyle(
                          color: isCatSelected
                              ? Colors.white
                              : AppTheme.textLight,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => _onCategoryChipSelected(cat.id),
                      ),
                    );
                  }),
                ],
              ),
            ),

            const Divider(color: Colors.white12, height: 16),

            // Lista de Componentes com Checkbox
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppTheme.accentPrimary,
                      ),
                    )
                  : _displayedItems.isEmpty
                  ? const Center(
                      child: Text(
                        'Nenhum componente encontrado.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: _displayedItems.length,
                      itemBuilder: (context, index) {
                        final item = _displayedItems[index];
                        final isSelected = _selectedById.containsKey(item.id);
                        final alreadyInList = widget.alreadyAddedItemIds
                            .contains(item.id);

                        return Card(
                          color: isSelected
                              ? AppTheme.accentPrimary.withValues(alpha: 0.15)
                              : AppTheme.surfaceDark,
                          margin: const EdgeInsets.symmetric(
                            vertical: 4,
                            horizontal: 4,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: isSelected
                                  ? AppTheme.accentPrimary
                                  : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: CheckboxListTile(
                            value: isSelected,
                            activeColor: AppTheme.accentPrimary,
                            checkColor: Colors.white,
                            onChanged: (_) => _toggleItem(item),
                            title: Text(
                              item.name,
                              style: const TextStyle(
                                color: AppTheme.textLight,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                            subtitle: Text(
                              alreadyInList
                                  ? '${item.categoryName} • Já adicionado na lista'
                                  : '${item.categoryName} • ${item.allowedTypes.map((t) => t.name).join(', ')}',
                              style: TextStyle(
                                color: alreadyInList
                                    ? Colors.amber
                                    : Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),

            // Rodapé com Contador e Confirmação
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppTheme.surfaceDark,
                border: Border(top: BorderSide(color: Colors.white12)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: selectedCount == 0
                      ? null
                      : () => Navigator.pop(
                          context,
                          _selectedById.values.toList(),
                        ),
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(
                    selectedCount == 0
                        ? 'SELECIONE OS COMPONENTES'
                        : 'ADICIONAR SELECIONADOS ($selectedCount)',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
