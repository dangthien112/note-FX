import 'package:flutter/material.dart';
import '../../models/models.dart';

class ChecklistNodeTile extends StatelessWidget {
  final CheckNode node;
  final ValueChanged<bool?> onChanged;
  final Function(CheckNode)? onToggleEnable;
  final int index;
  final bool isRoot;
  final Setup? setup;
  final ValueChanged<CheckNode>? onNodeSelected;

  const ChecklistNodeTile({
    super.key,
    required this.node,
    required this.onChanged,
    required this.index,
    required this.isRoot,
    required this.onToggleEnable,
    this.setup,
    required this.onNodeSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final badgeText = node.weight > 0 ? '${node.weight.round()}%' : '';

    if (node.type == NodeType.option) {
      return _buildOptionNode(context, colorScheme, badgeText);
    }

    if (node.type == NodeType.veto) {
      return _buildVetoNode(context, colorScheme);
    }

    return _buildQuestionNode(context, colorScheme, badgeText);
  }

  Widget _buildOptionNode(
      BuildContext context, ColorScheme colorScheme, String badgeText) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, top: 4, bottom: 4),
      child: Row(
        children: [
          Transform.scale(
            scale: 0.8,
            child: Checkbox(
              value: node.enabled,
              onChanged: (val) => onChanged(val ?? false),
              activeColor: colorScheme.primary,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              node.label,
              style: TextStyle(
                color: colorScheme.onSurface,
                fontSize: 12,
                decoration:
                    node.enabled ? TextDecoration.none : TextDecoration.lineThrough,
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              node.enabled
                  ? Icons.remove_circle_outline
                  : Icons.add_circle_outline,
              size: 18,
              color: colorScheme.onSurfaceVariant,
            ),
            onPressed: () => onToggleEnable?.call(node),
          ),
          if (badgeText.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: colorScheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                badgeText,
                style: TextStyle(
                  color: colorScheme.primary,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVetoNode(BuildContext context, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.red.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.block, color: Colors.red[300], size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              node.label,
              style: TextStyle(
                color: Colors.red[700],
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red, size: 16),
            onPressed: () => onToggleEnable?.call(node),
            tooltip: 'Xóa điều kiện phủ quyết',
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionNode(
      BuildContext context, ColorScheme colorScheme, String badgeText) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: node.enabled ? Colors.transparent : colorScheme.outline,
          width: node.enabled ? 0 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => onNodeSelected?.call(node),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(
                  node.type == NodeType.quantitative
                      ? Icons.numbers
                      : Icons.question_mark_outlined,
                  color: node.enabled
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    node.label,
                    style: TextStyle(
                      color: colorScheme.onSurface,
                      fontSize: 13,
                      fontWeight:
                          node.enabled ? FontWeight.w600 : FontWeight.normal,
                      decoration: node.enabled
                          ? TextDecoration.none
                          : TextDecoration.lineThrough,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (badgeText.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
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

class ChecklistProgressBar extends StatelessWidget {
  final List<CheckNode> nodes;
  final double threshold;
  final bool hasVeto;

  const ChecklistProgressBar({
    super.key,
    required this.nodes,
    required this.threshold,
    required this.hasVeto,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    int completedCount = 0;
    int totalCount = 0;

    for (var node in nodes) {
      if (!node.enabled) continue;
      totalCount++;

      if (node.type == NodeType.question || node.type == NodeType.option) {
        if (node.options.any((o) => o.selected)) completedCount++;
      } else if (node.type == NodeType.veto) {
        totalCount++;
        completedCount++;
      } else if (node.type == NodeType.quantitative) {
        totalCount++;
        if (node.quantitativeConfig != null) completedCount++;
      }
    }

    final progress = totalCount > 0 ? completedCount / totalCount : 0.0;
    final isOverThreshold = progress >= threshold;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 6,
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: colorScheme.outline, width: 1),
          ),
          child: FractionallySizedBox(
            widthFactor: progress.clamp(0.0, 1.0),
            child: Container(
              decoration: BoxDecoration(
                color: isOverThreshold
                    ? colorScheme.primary
                    : colorScheme.secondary,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Đã chọn $completedCount điều kiện',
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                fontSize: 10,
              ),
            ),
            Text(
              '${(progress * 100).round()}%',
              style: TextStyle(
                color: isOverThreshold
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        if (hasVeto)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '🔴 VETO: Chọn bất kỳ điều kiện nào trong nhóm "Bỏ entry" sẽ chặn lệnh ngay',
              style: TextStyle(
                color: colorScheme.error,
                fontSize: 10,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
      ],
    );
  }
}