class ReporteZDia {
  double caja1;
  double caja2;
  double caja3;
  double caja4;
  double caja5;
  double caja6;

  ReporteZDia({this.caja1 = 0, this.caja2 = 0, this.caja3 = 0, this.caja4 = 0, this.caja5 = 0, this.caja6 = 0});

  double get total => caja1 + caja2 + caja3 + caja4 + caja5 + caja6;

  Map<String, double> toMap() => {'caja1': caja1, 'caja2': caja2, 'caja3': caja3, 'caja4': caja4, 'caja5': caja5, 'caja6': caja6};

  factory ReporteZDia.fromMap(Map<dynamic, dynamic> map) => ReporteZDia(
    caja1: _n(map['caja1']), caja2: _n(map['caja2']), caja3: _n(map['caja3']),
    caja4: _n(map['caja4']), caja5: _n(map['caja5']), caja6: _n(map['caja6']),
  );

  static double _n(dynamic value) => value is num ? value.toDouble() : double.tryParse(value?.toString().replaceAll(',', '.') ?? '') ?? 0;
}
