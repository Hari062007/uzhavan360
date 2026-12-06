import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';

/// Searchable dynamic dropdown selector obeying >= 56dp target and >= 18sp text.
class SearchableDropdownField<T> extends StatelessWidget {
  final String label;
  final String hint;
  final T? value;
  final List<T> items;
  final String Function(T item) itemLabel;
  final String Function(T item)? itemSubtitle;
  final ValueChanged<T> onSelected;
  final bool enabled;

  const SearchableDropdownField({
    super.key,
    required this.label,
    required this.hint,
    required this.value,
    required this.items,
    required this.itemLabel,
    this.itemSubtitle,
    required this.onSelected,
    this.enabled = true,
  });

  Future<void> _openPicker(BuildContext context) async {
    if (!enabled || items.isEmpty) return;

    final selected = await showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.backgroundWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => _SearchSheet<T>(
        title: label,
        items: items,
        itemLabel: itemLabel,
        itemSubtitle: itemSubtitle,
      ),
    );
    if (selected != null) {
      onSelected(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final display = value != null ? itemLabel(value as T) : hint;
    final hasValue = value != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: AppConfig.minReadableTextSize,
            fontWeight: FontWeight.bold,
            color: AppColors.textDarkGreen,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: enabled && items.isNotEmpty ? () => _openPicker(context) : null,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppConfig.minTouchTargetSize,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: enabled ? AppColors.inputSurface : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: hasValue ? AppColors.primaryGreen : AppColors.borderGreen,
                width: hasValue ? 2 : 1.5,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    display,
                    style: TextStyle(
                      fontSize: AppConfig.minReadableTextSize,
                      fontWeight: hasValue ? FontWeight.w600 : FontWeight.normal,
                      color: hasValue
                          ? AppColors.textDarkGreen
                          : AppColors.textSecondaryGrey,
                    ),
                  ),
                ),
                Icon(
                  Icons.search_rounded,
                  color: enabled ? AppColors.iconGreen : Colors.grey,
                  size: AppConfig.minLargeIconSize,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchSheet<T> extends StatefulWidget {
  final String title;
  final List<T> items;
  final String Function(T) itemLabel;
  final String Function(T)? itemSubtitle;

  const _SearchSheet({
    required this.title,
    required this.items,
    required this.itemLabel,
    this.itemSubtitle,
  });

  @override
  State<_SearchSheet<T>> createState() => _SearchSheetState<T>();
}

class _SearchSheetState<T> extends State<_SearchSheet<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.items.where((item) {
      final text = widget.itemLabel(item).toLowerCase();
      final sub = widget.itemSubtitle?.call(item).toLowerCase() ?? '';
      final q = _query.trim().toLowerCase();
      return q.isEmpty || text.contains(q) || sub.contains(q);
    }).toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.65,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              TextField(
                autofocus: true,
                style: const TextStyle(fontSize: AppConfig.minReadableTextSize),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: widget.title,
                ),
                onChanged: (val) => setState(() => _query = val),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (ctx, i) {
                    final item = filtered[i];
                    final sub = widget.itemSubtitle?.call(item);
                    return ListTile(
                      minTileHeight: AppConfig.minTouchTargetSize,
                      leading: const Icon(
                        Icons.location_on_outlined,
                        color: AppColors.iconGreen,
                      ),
                      title: Text(
                        widget.itemLabel(item),
                        style: const TextStyle(
                          fontSize: AppConfig.minReadableTextSize,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: sub != null && sub.isNotEmpty
                          ? Text(sub, style: const TextStyle(fontSize: 15))
                          : null,
                      onTap: () => Navigator.of(context).pop(item),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
