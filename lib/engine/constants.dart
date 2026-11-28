/// Complete set of 40 CODATA 2018 physical constants.
library;

class PhysConst {
  final String name, symbol, unit, category;
  final double value;
  const PhysConst(
    this.name,
    this.symbol,
    this.value,
    this.unit, {
    this.category = 'Universal',
  });
}

const physicalConstants = <PhysConst>[
  // Universal (6)
  PhysConst('Speed of light in vacuum', 'c0', 299792458, 'm/s', category: 'Universal'),
  PhysConst('Planck constant', 'h', 6.62607015e-34, 'J s', category: 'Universal'),
  PhysConst('Reduced Planck constant', 'ħ', 1.054571817e-34, 'J s', category: 'Universal'),
  PhysConst('Gravitational constant', 'G', 6.67430e-11, 'm^3/(kg s^2)', category: 'Universal'),
  PhysConst('Vacuum electric permittivity', 'ε0', 8.8541878128e-12, 'F/m', category: 'Universal'),
  PhysConst('Vacuum magnetic permeability', 'μ0', 1.25663706212e-6, 'N/A^2', category: 'Universal'),

  // Electromagnetic (7)
  PhysConst('Elementary charge', 'e', 1.602176634e-19, 'C', category: 'Electromagnetic'),
  PhysConst('Magnetic flux quantum', 'Φ0', 2.067833848e-15, 'Wb', category: 'Electromagnetic'),
  PhysConst('Conductance quantum', 'G0', 7.748091729e-5, 'S', category: 'Electromagnetic'),
  PhysConst('Josephson constant', 'KJ', 4.835978484e14, 'Hz/V', category: 'Electromagnetic'),
  PhysConst('von Klitzing constant', 'RK', 25812.80745, 'Ω', category: 'Electromagnetic'),
  PhysConst('Bohr magneton', 'μB', 9.2740100783e-24, 'J/T', category: 'Electromagnetic'),
  PhysConst('Nuclear magneton', 'μN', 5.0507837461e-27, 'J/T', category: 'Electromagnetic'),

  // Atomic & Nuclear (19)
  PhysConst('Fine-structure constant', 'α', 7.2973525693e-3, '1', category: 'Atomic & Nuclear'),
  PhysConst('Rydberg constant', 'R∞', 10973731.568160, '1/m', category: 'Atomic & Nuclear'),
  PhysConst('Bohr radius', 'a0', 5.29177210903e-11, 'm', category: 'Atomic & Nuclear'),
  PhysConst('Electron mass', 'me', 9.1093837015e-31, 'kg', category: 'Atomic & Nuclear'),
  PhysConst('Proton mass', 'mp', 1.67262192369e-27, 'kg', category: 'Atomic & Nuclear'),
  PhysConst('Neutron mass', 'mn', 1.67492749804e-27, 'kg', category: 'Atomic & Nuclear'),
  PhysConst('Muon mass', 'mμ', 1.883531627e-28, 'kg', category: 'Atomic & Nuclear'),
  PhysConst('Tau mass', 'mτ', 3.16754e-27, 'kg', category: 'Atomic & Nuclear'),
  PhysConst('Deuteron mass', 'md', 3.3435837724e-27, 'kg', category: 'Atomic & Nuclear'),
  PhysConst('Alpha particle mass', 'mα', 6.6446573357e-27, 'kg', category: 'Atomic & Nuclear'),
  PhysConst('Electron magnetic moment', 'μe', -9.2847647043e-24, 'J/T', category: 'Atomic & Nuclear'),
  PhysConst('Proton magnetic moment', 'μp', 1.41060679736e-26, 'J/T', category: 'Atomic & Nuclear'),
  PhysConst('Neutron magnetic moment', 'μn', -9.6623651e-27, 'J/T', category: 'Atomic & Nuclear'),
  PhysConst('Muon magnetic moment', 'μμ', -4.49044830e-26, 'J/T', category: 'Atomic & Nuclear'),
  PhysConst('Electron g-factor', 'ge', -2.00231930436256, '1', category: 'Atomic & Nuclear'),
  PhysConst('Compton wavelength', 'λC', 2.42631023867e-12, 'm', category: 'Atomic & Nuclear'),
  PhysConst('Proton Compton wavelength', 'λCp', 1.32140985539e-15, 'm', category: 'Atomic & Nuclear'),
  PhysConst('Neutron Compton wavelength', 'λCn', 1.31959090581e-15, 'm', category: 'Atomic & Nuclear'),
  PhysConst('Classical electron radius', 're', 2.8179403262e-15, 'm', category: 'Atomic & Nuclear'),

  // Physico-Chemical & Adopted (8)
  PhysConst('Atomic mass unit', 'u', 1.66053906660e-27, 'kg', category: 'Physico-Chemical'),
  PhysConst('Avogadro constant', 'NA', 6.02214076e23, '1/mol', category: 'Physico-Chemical'),
  PhysConst('Boltzmann constant', 'k', 1.380649e-23, 'J/K', category: 'Physico-Chemical'),
  PhysConst('Molar gas constant', 'R', 8.314462618, 'J/(mol K)', category: 'Physico-Chemical'),
  PhysConst('Faraday constant', 'F', 96485.33212, 'C/mol', category: 'Physico-Chemical'),
  PhysConst('Stefan-Boltzmann constant', 'σ', 5.670374419e-8, 'W/(m^2 K^4)', category: 'Physico-Chemical'),
  PhysConst('Standard gravity', 'g', 9.80665, 'm/s^2', category: 'Adopted'),
  PhysConst('Standard atmosphere', 'atm', 101325, 'Pa', category: 'Adopted'),
];
