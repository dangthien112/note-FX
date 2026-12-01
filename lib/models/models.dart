import 'dart:convert';

// ============ ENUMS ============

enum NodeType {
  question,
  option,
  veto,
  quantitative;

  static NodeType fromName(String? n) {
    return NodeType.values.firstWhere(
        (e) => e.name == n, orElse: () => NodeType.question);
  }
}

// ============ OPTION ============

class OptionNode {
  final String id;
  final String label;
  bool selected;
  final String? parentQuestionId;

  OptionNode({
    required this.id,
    required this.label,
    this.selected = false,
    this.parentQuestionId,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'selected': selected,
        'parentQuestionId': parentQuestionId,
      };

  factory OptionNode.fromJson(Map<String, dynamic> json) => OptionNode(
        id: json['id'] as String,
        label: json['label'] as String,
        selected: json['selected'] == true,
        parentQuestionId: json['parentQuestionId'] as String?,
      );
}

// ============ QUANTITATIVE CONFIG ============

class QuantitativeConfig {
  final String metricType; // risk_percent, tp_sl_ratio, spread, ...
  final String thresholdType; // less_than, greater_than, equal
  final double thresholdValue;
  final String? customFormula;

  QuantitativeConfig({
    required this.metricType,
    required this.thresholdType,
    required this.thresholdValue,
    this.customFormula,
  });

  Map<String, dynamic> toJson() => {
        'metricType': metricType,
        'thresholdType': thresholdType,
        'thresholdValue': thresholdValue,
        'customFormula': customFormula,
      };

  factory QuantitativeConfig.fromJson(Map<String, dynamic> json) =>
      QuantitativeConfig(
        metricType: json['metricType'] as String,
        thresholdType: json['thresholdType'] as String,
        thresholdValue: (json['thresholdValue'] as num).toDouble(),
        customFormula: json['customFormula'] as String?,
      );
}

// ============ CHECK NODE ============

class CheckNode {
  final String id;
  String label;
  final NodeType type;
  final String? parentId;
  double weight;
  int order;
  bool enabled;
  String? valueType;
  List<OptionNode> options;
  QuantitativeConfig? quantitativeConfig;
  String? vetoMessage;

  /// true: chỉ được chọn MỘT lựa chọn (radio - VD: uptrend HOẶC downtrend).
  /// false: được chọn NHIỀU lựa chọn cùng lúc (checkbox - VD: FVG + vùng giá tốt/xấu).
  bool exclusive;

  /// Cảnh báo: nếu tick vào → chặn lệnh.
  bool isVetoWarning;

  CheckNode({
    required this.id,
    required this.label,
    this.type = NodeType.question,
    this.parentId,
    this.weight = 0,
    this.order = 0,
    this.enabled = true,
    this.valueType,
    List<OptionNode>? options,
    this.quantitativeConfig,
    this.vetoMessage,
    this.exclusive = false,
    this.isVetoWarning = false,
  }) : options = options ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'type': type.name,
        'parentId': parentId,
        'weight': weight,
        'order': order,
        'enabled': enabled,
        'valueType': valueType,
        'options': options.map((o) => o.toJson()).toList(),
        'quantitativeConfig': quantitativeConfig?.toJson(),
        'vetoMessage': vetoMessage,
        'exclusive': exclusive,
        'isVetoWarning': isVetoWarning,
      };

  factory CheckNode.fromJson(Map<String, dynamic> json) => CheckNode(
        id: json['id'] as String,
        label: json['label'] as String,
        type: NodeType.fromName(json['type'] as String),
        parentId: json['parentId'] as String?,
        weight: (json['weight'] as num?)?.toDouble() ?? 0,
        order: json['order'] as int? ?? 0,
        enabled: json['enabled'] == true || json['enabled'] == 1,
        valueType: json['valueType'] as String?,
        options: (json['options'] as List<dynamic>?)
                ?.map((o) => OptionNode.fromJson(o as Map<String, dynamic>))
                .toList() ??
            [],
        quantitativeConfig: json['quantitativeConfig'] != null
            ? QuantitativeConfig.fromJson(
                json['quantitativeConfig'] as Map<String, dynamic>)
            : null,
        vetoMessage: json['vetoMessage'] as String?,
        exclusive: json['exclusive'] == true,
        isVetoWarning: json['isVetoWarning'] == true,
      );

  CheckNode copyWith({
    String? label,
    double? weight,
    int? order,
    bool? enabled,
    String? valueType,
    List<OptionNode>? options,
    QuantitativeConfig? quantitativeConfig,
    String? vetoMessage,
    bool? exclusive,
    bool? isVetoWarning,
  }) =>
      CheckNode(
        id: id,
        label: label ?? this.label,
        type: type,
        parentId: parentId,
        weight: weight ?? this.weight,
        order: order ?? this.order,
        enabled: enabled ?? this.enabled,
        valueType: valueType ?? this.valueType,
        options: options ?? this.options,
        quantitativeConfig: quantitativeConfig ?? this.quantitativeConfig,
        vetoMessage: vetoMessage ?? this.vetoMessage,
        exclusive: exclusive ?? this.exclusive,
        isVetoWarning: isVetoWarning ?? this.isVetoWarning,
      );
}

// ============ CHECKLIST (cây điều kiện - sửa được) ============

class Checklist {
  final String id;
  String name;
  String? description;
  double threshold; // % "đủ điều kiện"
  List<CheckNode> nodes; // flat list, phân cấp qua parentId
  int version;
  final DateTime createdAt;
  DateTime updatedAt;

  Checklist({
    required this.id,
    required this.name,
    this.description,
    this.threshold = 80.0,
    List<CheckNode>? nodes,
    this.version = 1,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : nodes = nodes ?? [],
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  CheckNode get root =>
      nodes.firstWhere((n) => n.parentId == null, orElse: () => nodes.first);

  List<CheckNode> childrenOf(String? parentId) =>
      nodes.where((n) => n.parentId == parentId).toList()..sort((a, b) => a.order.compareTo(b.order));

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'threshold': threshold,
        'nodes': nodes.map((n) => n.toJson()).toList(),
        'version': version,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Checklist.fromJson(Map<String, dynamic> json) => Checklist(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        threshold: (json['threshold'] as num?)?.toDouble() ?? 80.0,
        nodes: (json['nodes'] as List<dynamic>?)
                ?.map((n) => CheckNode.fromJson(n as Map<String, dynamic>))
                .toList() ??
            [],
        version: json['version'] as int? ?? 1,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
            DateTime.now(),
      );

  String toEncodableString() => jsonEncode(toJson());
  factory Checklist.fromEncodableString(String s) =>
      Checklist.fromJson(jsonDecode(s) as Map<String, dynamic>);
}

// ============ TRADE ============

enum WinLoss { WIN, LOSS, BE }
enum ExitType { SL, TP, MANUAL, TIME }

enum TradeStatus {
  pending, // Chờ khớp
  filled, // Đã khớp
  closed, // Đã đóng
}

class Trade {
  final String id;
  final String setupId;
  final String? checklistId;
  String plan; // Tên plan vào lệnh
  final DateTime entryTime;
  String pair;
  String direction; // LONG / SHORT
  double lotSize;
  double entryPrice;
  double? stopLoss;
  double? takeProfit;
  DateTime? exitTime;
  double? exitPrice;
  ExitType exitType;
  double pnl; // pips hoặc tiền tệ gốc
  double pnlPercent;
  WinLoss winLoss;
  bool checklistPassed; // có đủ điều kiện không
  double checklistProgress; // 0.0 - 1.0
  bool vetoTriggered;
  String? violationReason;
  String? notes;
  TradeStatus status; // Trạng thái của lệnh
  DateTime? filledTime; // Ngày khớp lệnh
  final DateTime createdAt;
  DateTime updatedAt;

  Trade({
    required this.id,
    required this.setupId,
    this.checklistId,
    this.plan = '',
    required this.entryTime,
    required this.pair,
    required this.direction,
    required this.lotSize,
    required this.entryPrice,
    this.stopLoss,
    this.takeProfit,
    this.exitTime,
    this.exitPrice,
    this.exitType = ExitType.MANUAL,
    this.pnl = 0,
    this.pnlPercent = 0,
    this.winLoss = WinLoss.BE,
    this.checklistPassed = false,
    this.checklistProgress = 0,
    this.vetoTriggered = false,
    this.violationReason,
    this.notes,
    this.status = TradeStatus.pending,
    this.filledTime,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'setupId': setupId,
        'checklistId': checklistId,
        'plan': plan,
        'entryTime': entryTime.toIso8601String(),
        'pair': pair,
        'direction': direction,
        'lotSize': lotSize,
        'entryPrice': entryPrice,
        'stopLoss': stopLoss,
        'takeProfit': takeProfit,
        'exitTime': exitTime?.toIso8601String(),
        'exitPrice': exitPrice,
        'exitType': exitType.name,
        'pnl': pnl,
        'pnlPercent': pnlPercent,
        'winLoss': winLoss.name,
        'checklistPassed': checklistPassed,
        'checklistProgress': checklistProgress,
        'vetoTriggered': vetoTriggered,
        'violationReason': violationReason,
        'notes': notes,
        'status': status.name,
        'filledTime': filledTime?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Trade.fromJson(Map<String, dynamic> json) => Trade(
        id: json['id'] as String,
        setupId: json['setupId'] as String,
        checklistId: json['checklistId'] as String?,
        plan: json['plan'] as String? ?? '',
        entryTime: DateTime.tryParse(json['entryTime'] as String) ??
            DateTime.now(),
        pair: json['pair'] as String,
        direction: json['direction'] as String,
        lotSize: (json['lotSize'] as num).toDouble(),
        entryPrice: (json['entryPrice'] as num).toDouble(),
        stopLoss: (json['stopLoss'] as num?)?.toDouble(),
        takeProfit: (json['takeProfit'] as num?)?.toDouble(),
        exitTime: json['exitTime'] != null
            ? DateTime.tryParse(json['exitTime'] as String)
            : null,
        exitPrice: (json['exitPrice'] as num?)?.toDouble(),
        exitType: ExitType.values
            .firstWhere((e) => e.name == json['exitType'],
                orElse: () => ExitType.MANUAL),
        pnl: (json['pnl'] as num?)?.toDouble() ?? 0,
        pnlPercent: (json['pnlPercent'] as num?)?.toDouble() ?? 0,
        winLoss: WinLoss.values
            .firstWhere((e) => e.name == json['winLoss'],
                orElse: () => WinLoss.BE),
        checklistPassed: json['checklistPassed'] == true,
        checklistProgress: (json['checklistProgress'] as num?)?.toDouble() ?? 0,
        vetoTriggered: json['vetoTriggered'] == true,
        violationReason: json['violationReason'] as String?,
        notes: json['notes'] as String?,
        status: TradeStatus.values
            .firstWhere((e) => e.name == json['status'],
                orElse: () => TradeStatus.pending),
        filledTime: json['filledTime'] != null
            ? DateTime.tryParse(json['filledTime'] as String)
            : null,
      );

  String toEncodableString() => jsonEncode(toJson());
  factory Trade.fromEncodableString(String s) =>
      Trade.fromJson(jsonDecode(s) as Map<String, dynamic>);
}

// ============ SETUP ============

class Setup {
  final String id;
  String name;
  String description;
  String? currencyPair;
  String? timeframe;
  String? bias;
  String? checklistId;
  int minTrades;
  int maxTrades;
  String status; // ACTIVE, ARCHIVED
  double winRateThreshold;
  bool autoDisableOnLowWinRate;
  final DateTime createdAt;
  DateTime updatedAt;

  Setup({
    required this.id,
    required this.name,
    this.description = '',
    this.currencyPair,
    this.timeframe,
    this.bias,
    this.checklistId,
    this.minTrades = 10,
    this.maxTrades = 100,
    this.status = 'ACTIVE',
    this.winRateThreshold = 50.0,
    this.autoDisableOnLowWinRate = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'currencyPair': currencyPair,
        'timeframe': timeframe,
        'bias': bias,
        'checklistId': checklistId,
        'minTrades': minTrades,
        'maxTrades': maxTrades,
        'status': status,
        'winRateThreshold': winRateThreshold,
        'autoDisableOnLowWinRate': autoDisableOnLowWinRate,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Setup.fromJson(Map<String, dynamic> json) => Setup(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String? ?? '',
        currencyPair: json['currencyPair'] as String?,
        timeframe: json['timeframe'] as String?,
        bias: json['bias'] as String?,
        checklistId: json['checklistId'] as String?,
        minTrades: json['minTrades'] as int? ?? 10,
        maxTrades: json['maxTrades'] as int? ?? 100,
        status: json['status'] as String? ?? 'ACTIVE',
        winRateThreshold: (json['winRateThreshold'] as num?)?.toDouble() ?? 50.0,
        autoDisableOnLowWinRate: json['autoDisableOnLowWinRate'] == true,
      );

  String toEncodableString() => jsonEncode(toJson());
  factory Setup.fromEncodableString(String s) =>
      Setup.fromJson(jsonDecode(s) as Map<String, dynamic>);
}

// ============ APP SETTINGS ============

class AppSettings {
  double capital; // vốn giao dịch
  double maxDailyLoss; // % mất tối đa mỗi ngày
  int maxConsecutiveLosses; // chặn lệnh sau N lệnh thua
  String currency;
  List<String> forexPairs;
  List<String> plans;

  AppSettings({
    this.capital = 10000,
    this.maxDailyLoss = 3.0,
    this.maxConsecutiveLosses = 3,
    this.currency = 'USD',
    this.forexPairs = const [
      'EURUSD', 'GBPUSD', 'USDJPY', 'AUDUSD', 'NZDUSD',
    ],
    this.plans = const [
      'SMC 4H', 'Reversal H4', 'Trend Following', 'POI/FVG',
    ],
  });

  Map<String, dynamic> toJson() => {
        'capital': capital,
        'maxDailyLoss': maxDailyLoss,
        'maxConsecutiveLosses': maxConsecutiveLosses,
        'currency': currency,
        'forexPairs': forexPairs,
        'plans': plans,
      };

  AppSettings copyWith({
    double? capital,
    double? maxDailyLoss,
    int? maxConsecutiveLosses,
    String? currency,
    List<String>? forexPairs,
    List<String>? plans,
  }) =>
      AppSettings(
        capital: capital ?? this.capital,
        maxDailyLoss: maxDailyLoss ?? this.maxDailyLoss,
        maxConsecutiveLosses: maxConsecutiveLosses ?? this.maxConsecutiveLosses,
        currency: currency ?? this.currency,
        forexPairs: forexPairs ?? this.forexPairs,
        plans: plans ?? this.plans,
      );

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        capital: (json['capital'] as num?)?.toDouble() ?? 10000,
        maxDailyLoss: (json['maxDailyLoss'] as num?)?.toDouble() ?? 3.0,
        maxConsecutiveLosses: json['maxConsecutiveLosses'] as int? ?? 3,
        currency: json['currency'] as String? ?? 'USD',
        forexPairs: (json['forexPairs'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            ['EURUSD', 'GBPUSD', 'USDJPY', 'AUDUSD', 'NZDUSD'],
        plans: (json['plans'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            ['SMC 4H', 'Reversal H4', 'Trend Following', 'POI/FVG'],
      );
}