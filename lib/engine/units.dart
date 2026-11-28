/// Full offline unit conversion registry (20 categories, 130+ units)
/// cross-checked and backed with `package:units_converter` for nonlinear
/// Temperature and Fuel Consumption conversions.
library;

import 'package:units_converter/units_converter.dart' as uc;

class UnitDef {
  final String symbol;
  final double toBase; // multiply to reach the base unit (linear categories)
  const UnitDef(this.symbol, this.toBase);
}

const unitCategories = <String, List<UnitDef>>{
  'Length (m)': [
    UnitDef('m', 1),
    UnitDef('km', 1000),
    UnitDef('cm', 0.01),
    UnitDef('mm', 0.001),
    UnitDef('μm', 1e-6),
    UnitDef('nm', 1e-9),
    UnitDef('pm', 1e-12),
    UnitDef('Å', 1e-10),
    UnitDef('in', 0.0254),
    UnitDef('ft', 0.3048),
    UnitDef('yd', 0.9144),
    UnitDef('mi', 1609.344),
    UnitDef('nmi', 1852),
    UnitDef('au', 149597870700),
    UnitDef('ly', 9460730472580800),
    UnitDef('pc', 3.0856775814913673e16),
  ],
  'Area (m²)': [
    UnitDef('m2', 1),
    UnitDef('cm2', 1e-4),
    UnitDef('mm2', 1e-6),
    UnitDef('a', 100),
    UnitDef('ha', 1e4),
    UnitDef('km2', 1e6),
    UnitDef('in2', 0.00064516),
    UnitDef('ft2', 0.09290304),
    UnitDef('yd2', 0.83612736),
    UnitDef('acre', 4046.8564224),
    UnitDef('mi2', 2589988.110336),
  ],
  'Volume (L)': [
    UnitDef('L', 1),
    UnitDef('mL', 0.001),
    UnitDef('μL', 1e-6),
    UnitDef('m3', 1000),
    UnitDef('cm3', 0.001),
    UnitDef('gal(US)', 3.785411784),
    UnitDef('gal(UK)', 4.54609),
    UnitDef('qt(US)', 0.946352946),
    UnitDef('pt(US)', 0.473176473),
    UnitDef('cup(US)', 0.2365882365),
    UnitDef('fl oz(US)', 0.0295735295625),
  ],
  'Mass (kg)': [
    UnitDef('kg', 1),
    UnitDef('g', 0.001),
    UnitDef('mg', 1e-6),
    UnitDef('μg', 1e-9),
    UnitDef('t', 1000),
    UnitDef('lb', 0.45359237),
    UnitDef('oz', 0.028349523125),
    UnitDef('st', 6.35029318),
    UnitDef('slug', 14.5939029372),
    UnitDef('u', 1.66053906660e-27),
  ],
  'Time (s)': [
    UnitDef('s', 1),
    UnitDef('ms', 0.001),
    UnitDef('μs', 1e-6),
    UnitDef('ns', 1e-9),
    UnitDef('min', 60),
    UnitDef('h', 3600),
    UnitDef('day', 86400),
    UnitDef('week', 604800),
    UnitDef('yr', 31557600),
  ],
  'Speed (m/s)': [
    UnitDef('m/s', 1),
    UnitDef('km/h', 1 / 3.6),
    UnitDef('cm/s', 0.01),
    UnitDef('ft/s', 0.3048),
    UnitDef('mph', 0.44704),
    UnitDef('kn', 0.5144444444444445),
  ],
  'Acceleration (m/s²)': [
    UnitDef('m/s2', 1),
    UnitDef('cm/s2', 0.01),
    UnitDef('ft/s2', 0.3048),
    UnitDef('g0', 9.80665),
  ],
  'Force (N)': [
    UnitDef('N', 1),
    UnitDef('kN', 1000),
    UnitDef('dyn', 1e-5),
    UnitDef('kgf', 9.80665),
    UnitDef('lbf', 4.4482216152605),
  ],
  'Pressure (Pa)': [
    UnitDef('Pa', 1),
    UnitDef('hPa', 100),
    UnitDef('kPa', 1000),
    UnitDef('MPa', 1e6),
    UnitDef('bar', 1e5),
    UnitDef('mbar', 100),
    UnitDef('atm', 101325),
    UnitDef('mmHg', 133.322387415),
    UnitDef('Torr', 101325 / 760),
    UnitDef('psi', 6894.757293168),
  ],
  'Energy (J)': [
    UnitDef('J', 1),
    UnitDef('kJ', 1000),
    UnitDef('MJ', 1e6),
    UnitDef('erg', 1e-7),
    UnitDef('cal', 4.184),
    UnitDef('kcal', 4184),
    UnitDef('eV', 1.602176634e-19),
    UnitDef('Wh', 3600),
    UnitDef('kWh', 3.6e6),
    UnitDef('Btu', 1055.05585262),
    UnitDef('ft·lbf', 1.3558179483314),
  ],
  'Power (W)': [
    UnitDef('W', 1),
    UnitDef('mW', 0.001),
    UnitDef('kW', 1000),
    UnitDef('MW', 1e6),
    UnitDef('hp', 745.6998715822702),
    UnitDef('Btu/h', 1055.05585262 / 3600),
  ],
  'Temperature': [
    UnitDef('C', 1),
    UnitDef('K', 1),
    UnitDef('F', 1),
    UnitDef('R', 1),
  ],
  'Angle': [
    UnitDef('rad', 1),
    UnitDef('deg', 0.017453292519943295),
    UnitDef('grad', 0.015707963267948967),
    UnitDef('arcmin', 0.017453292519943295 / 60),
    UnitDef('arcsec', 0.017453292519943295 / 3600),
    UnitDef('rev', 6.283185307179586),
  ],
  'Frequency (Hz)': [
    UnitDef('Hz', 1),
    UnitDef('kHz', 1e3),
    UnitDef('MHz', 1e6),
    UnitDef('GHz', 1e9),
    UnitDef('rpm', 1 / 60),
  ],
  'Density (kg/m³)': [
    UnitDef('kg/m3', 1),
    UnitDef('g/cm3', 1000),
    UnitDef('g/L', 1),
    UnitDef('lb/ft3', 16.01846337396),
    UnitDef('lb/gal', 119.8264273169),
  ],
  'Torque (N·m)': [
    UnitDef('N·m', 1),
    UnitDef('N·cm', 0.01),
    UnitDef('kgf·m', 9.80665),
    UnitDef('lbf·ft', 1.3558179483314),
  ],
  'Digital Data (B)': [
    UnitDef('bit', 0.125),
    UnitDef('B', 1),
    UnitDef('KB', 1e3),
    UnitDef('MB', 1e6),
    UnitDef('GB', 1e9),
    UnitDef('TB', 1e12),
    UnitDef('KiB', 1024),
    UnitDef('MiB', 1048576),
    UnitDef('GiB', 1073741824),
  ],
  'Fuel Consumption': [
    UnitDef('km/L', 1),
    UnitDef('L/100km', 1),
    UnitDef('mpg(US)', 1),
    UnitDef('mpg(UK)', 1),
  ],
  'Illuminance (lx)': [
    UnitDef('lx', 1),
    UnitDef('klx', 1000),
    UnitDef('fc', 10.763910416709722),
  ],
  'Electric Charge (C)': [
    UnitDef('C', 1),
    UnitDef('mC', 0.001),
    UnitDef('μC', 1e-6),
    UnitDef('mAh', 3.6),
    UnitDef('Ah', 3600),
  ],
};

int get totalUnitCount =>
    unitCategories.values.fold(0, (sum, list) => sum + list.length);

double convertUnit(double v, String category, String from, String to) {
  final units = unitCategories[category];
  if (units == null) throw ArgumentError('Unknown category: $category');
  if (from == to) return v;

  if (category == 'Temperature') {
    final tMap = {
      'C': uc.TEMPERATURE.celsius,
      'K': uc.TEMPERATURE.kelvin,
      'F': uc.TEMPERATURE.fahrenheit,
      'R': uc.TEMPERATURE.rankine,
    };
    final f = tMap[from];
    final t = tMap[to];
    if (f == null || t == null) throw ArgumentError('Unknown temperature unit');
    final prop = uc.Temperature()..convert(f, v);
    return prop.getUnit(t).value!;
  }

  if (category == 'Fuel Consumption') {
    final fMap = {
      'km/L': uc.FUEL_CONSUMPTION.kilometersPerLiter,
      'L/100km': uc.FUEL_CONSUMPTION.litersPer100km,
      'mpg(US)': uc.FUEL_CONSUMPTION.milesPerUsGallon,
      'mpg(UK)': uc.FUEL_CONSUMPTION.milesPerImperialGallon,
    };
    final f = fMap[from];
    final t = fMap[to];
    if (f == null || t == null) throw ArgumentError('Unknown fuel unit');
    final prop = uc.FuelConsumption()..convert(f, v);
    return prop.getUnit(t).value!;
  }

  final f = units.firstWhere((u) => u.symbol == from).toBase;
  final t = units.firstWhere((u) => u.symbol == to).toBase;
  return v * f / t;
}
