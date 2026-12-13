// Curated medicine directory (MIMS-like) for primary care in Pakistan.
//
// Organised by therapeutic class. Each entry has a generic name, an example
// brand, strength, form, class and an approximate MRP (PKR). Prices are indicative
// sample values, not live market data. The full DRAP registered-drug list can be
// dropped into `kMedDirectory` later without touching the picker.

class MedEntry {
  final String g; // generic name
  final String br; // example brand
  final String st; // strength / pack
  final String form; // tablet, syrup, injection, drops, cream…
  final String cls; // therapeutic class
  final double mrp; // approximate MRP in PKR
  const MedEntry(this.g, this.br, this.st, this.form, this.cls, this.mrp);
}

class MedClass {
  final String title;
  final List<MedEntry> meds;
  const MedClass(this.title, this.meds);
}

const List<MedClass> kMedDirectory = [
  MedClass('Analgesics and antipyretics', [
    MedEntry('Paracetamol', 'Panadol', '500 mg', 'tablet', 'analgesic', 3),
    MedEntry('Paracetamol', 'Calpol', '120 mg/5 mL', 'syrup', 'analgesic', 60),
    MedEntry('Ibuprofen', 'Brufen', '400 mg', 'tablet', 'nsaid', 6),
    MedEntry('Diclofenac', 'Voltral', '50 mg', 'tablet', 'nsaid', 8),
    MedEntry('Diclofenac', 'Voltral', '75 mg / 3 mL', 'injection', 'nsaid', 60),
    MedEntry('Aspirin', 'Disprin', '300 mg', 'tablet', 'nsaid', 4),
    MedEntry('Tramadol', 'Tramal', '50 mg', 'capsule', 'opioid', 15),
  ]),
  MedClass('Antibiotics — penicillins', [
    MedEntry('Amoxicillin', 'Amoxil', '500 mg', 'capsule', 'penicillin', 25),
    MedEntry('Amoxicillin', 'Amoxil', '125 mg/5 mL', 'syrup', 'penicillin', 120),
    MedEntry('Co-amoxiclav', 'Augmentin', '625 mg', 'tablet', 'penicillin', 60),
    MedEntry('Ampicillin', 'Ampilox', '500 mg', 'capsule', 'penicillin', 15),
    MedEntry('Cloxacillin', 'Orbenin', '500 mg', 'capsule', 'penicillin', 18),
  ]),
  MedClass('Antibiotics — cephalosporins', [
    MedEntry('Cefixime', 'Cefspan', '400 mg', 'capsule', 'cephalosporin', 95),
    MedEntry('Cefuroxime', 'Zinnat', '250 mg', 'tablet', 'cephalosporin', 70),
    MedEntry('Ceftriaxone', 'Rocephin', '1 g', 'injection', 'cephalosporin', 220),
    MedEntry('Cephalexin', 'Keflex', '500 mg', 'capsule', 'cephalosporin', 30),
  ]),
  MedClass('Antibiotics — macrolides', [
    MedEntry('Azithromycin', 'Zithromax', '500 mg', 'tablet', 'macrolide', 120),
    MedEntry('Azithromycin', 'Zithromax', '200 mg/5 mL', 'syrup', 'macrolide', 180),
    MedEntry('Clarithromycin', 'Klacid', '500 mg', 'tablet', 'macrolide', 90),
    MedEntry('Erythromycin', 'Erythrocin', '250 mg', 'tablet', 'macrolide', 20),
  ]),
  MedClass('Antibiotics — quinolones', [
    MedEntry('Ciprofloxacin', 'Ciproxin', '500 mg', 'tablet', 'quinolone', 35),
    MedEntry('Levofloxacin', 'Levoxin', '500 mg', 'tablet', 'quinolone', 55),
    MedEntry('Moxifloxacin', 'Avelox', '400 mg', 'tablet', 'quinolone', 150),
  ]),
  MedClass('Antibiotics — others', [
    MedEntry('Metronidazole', 'Flagyl', '400 mg', 'tablet', 'nitroimidazole', 7),
    MedEntry('Doxycycline', 'Vibramycin', '100 mg', 'capsule', 'tetracycline', 12),
    MedEntry('Co-trimoxazole', 'Septrin', '480 mg', 'tablet', 'sulfa', 10),
    MedEntry('Nitrofurantoin', 'Macrodantin', '100 mg', 'capsule', 'nitrofuran', 20),
    MedEntry('Linezolid', 'Zyvox', '600 mg', 'tablet', 'oxazolidinone', 300),
  ]),
  MedClass('Antihistamines and anti-allergy', [
    MedEntry('Cetirizine', 'Zyrtec', '10 mg', 'tablet', 'antihistamine', 8),
    MedEntry('Loratadine', 'Clarityn', '10 mg', 'tablet', 'antihistamine', 10),
    MedEntry('Fexofenadine', 'Telfast', '120 mg', 'tablet', 'antihistamine', 25),
    MedEntry('Chlorpheniramine', 'Piriton', '4 mg', 'tablet', 'antihistamine', 3),
  ]),
  MedClass('Respiratory', [
    MedEntry('Salbutamol', 'Ventolin', '100 mcg', 'inhaler', 'beta2', 450),
    MedEntry('Salbutamol', 'Ventolin', '2 mg/5 mL', 'syrup', 'beta2', 60),
    MedEntry('Montelukast', 'Singulair', '10 mg', 'tablet', 'leukotriene', 30),
    MedEntry('Ipratropium', 'Atrovent', '20 mcg', 'inhaler', 'anticholinergic', 350),
    MedEntry('Budesonide', 'Pulmicort', '200 mcg', 'inhaler', 'corticosteroid', 400),
  ]),
  MedClass('Stomach and acid (PPIs, antacids)', [
    MedEntry('Omeprazole', 'Risek', '20 mg', 'capsule', 'ppi', 15),
    MedEntry('Esomeprazole', 'Nexium', '40 mg', 'tablet', 'ppi', 40),
    MedEntry('Pantoprazole', 'Pantoloc', '40 mg', 'tablet', 'ppi', 25),
    MedEntry('Ranitidine', 'Zantac', '150 mg', 'tablet', 'h2blocker', 5),
    MedEntry('Domperidone', 'Motilium', '10 mg', 'tablet', 'prokinetic', 8),
    MedEntry('Metoclopramide', 'Plasil', '10 mg', 'tablet', 'prokinetic', 4),
  ]),
  MedClass('Antiemetics', [
    MedEntry('Ondansetron', 'Zofran', '4 mg', 'tablet', 'antiemetic', 70),
    MedEntry('Ondansetron', 'Zofran', '4 mg / 2 mL', 'injection', 'antiemetic', 40),
  ]),
  MedClass('Diabetes', [
    MedEntry('Metformin', 'Glucophage', '500 mg', 'tablet', 'biguanide', 6),
    MedEntry('Glimepiride', 'Amaryl', '2 mg', 'tablet', 'sulfonylurea', 15),
    MedEntry('Sitagliptin', 'Januvia', '100 mg', 'tablet', 'dpp4', 60),
    MedEntry('Insulin glargine', 'Lantus', '100 IU/mL', 'injection', 'insulin', 1500),
  ]),
  MedClass('Blood pressure and heart', [
    MedEntry('Amlodipine', 'Norvasc', '5 mg', 'tablet', 'ccb', 12),
    MedEntry('Lisinopril', 'Zestril', '10 mg', 'tablet', 'acei', 15),
    MedEntry('Losartan', 'Cozaar', '50 mg', 'tablet', 'arb', 20),
    MedEntry('Atenolol', 'Tenormin', '50 mg', 'tablet', 'betablocker', 6),
    MedEntry('Atorvastatin', 'Lipitor', '20 mg', 'tablet', 'statin', 25),
    MedEntry('Aspirin (low dose)', 'Loprin', '75 mg', 'tablet', 'antiplatelet', 3),
    MedEntry('Clopidogrel', 'Plavix', '75 mg', 'tablet', 'antiplatelet', 45),
  ]),
  MedClass('Diuretics', [
    MedEntry('Furosemide', 'Lasix', '40 mg', 'tablet', 'diuretic', 5),
    MedEntry('Spironolactone', 'Aldactone', '25 mg', 'tablet', 'diuretic', 8),
  ]),
  MedClass('Vitamins and minerals', [
    MedEntry('Iron + folic acid', 'Ferrous fumarate', '60 mg + 400 mcg', 'tablet', 'iron', 5),
    MedEntry('Calcium carbonate', 'Caltrate', '500 mg', 'tablet', 'calcium', 7),
    MedEntry('Vitamin D3', 'D-Cure', '200,000 IU', 'injection', 'vitamin', 150),
    MedEntry('Multivitamin', 'Supradyn', 'tablet', 'tablet', 'vitamin', 15),
    MedEntry('Zinc', 'Zinco', '20 mg', 'tablet', 'mineral', 8),
  ]),
  MedClass('Corticosteroids', [
    MedEntry('Prednisolone', 'Deltacortril', '5 mg', 'tablet', 'corticosteroid', 10),
    MedEntry('Dexamethasone', 'Decadron', '4 mg/mL', 'injection', 'corticosteroid', 25),
    MedEntry('Hydrocortisone', 'Solu-Cortef', '100 mg', 'injection', 'corticosteroid', 60),
  ]),
  MedClass('Antifungals', [
    MedEntry('Fluconazole', 'Diflucan', '150 mg', 'capsule', 'antifungal', 120),
    MedEntry('Clotrimazole', 'Canesten', '1% cream', 'cream', 'antifungal', 90),
    MedEntry('Miconazole', 'Daktarin', '2% cream', 'cream', 'antifungal', 110),
  ]),
  MedClass('Anthelmintics (deworming)', [
    MedEntry('Albendazole', 'Zentel', '400 mg', 'tablet', 'anthelmintic', 30),
    MedEntry('Mebendazole', 'Vermox', '100 mg', 'tablet', 'anthelmintic', 20),
  ]),
  MedClass('Eye and ear', [
    MedEntry('Ciprofloxacin', 'Ciloxan', '0.3% drops', 'drops', 'antibiotic', 80),
    MedEntry('Moxifloxacin', 'Vigamox', '0.5% drops', 'drops', 'antibiotic', 220),
    MedEntry('Tobramycin', 'Tobrex', '0.3% drops', 'drops', 'antibiotic', 130),
    MedEntry('Ciprofloxacin + dexamethasone', 'Ciprodex', 'ear drops', 'drops', 'antibiotic', 150),
  ]),
  MedClass('Skin and topical', [
    MedEntry('Betamethasone', 'Betnovate', '0.1% cream', 'cream', 'corticosteroid', 80),
    MedEntry('Mupirocin', 'Bactroban', '2% ointment', 'ointment', 'antibiotic', 200),
    MedEntry('Fusidic acid', 'Fucidin', '2% cream', 'cream', 'antibiotic', 150),
    MedEntry('Calamine', 'Caladryl', 'lotion', 'lotion', 'antipruritic', 70),
  ]),
  MedClass('Hormonal and contraception', [
    MedEntry('Combined oral contraceptive', 'Nordette', '1 cycle', 'tablet', 'coc', 150),
    MedEntry('Medroxyprogesterone', 'Depo-Provera', '150 mg', 'injection', 'progestin', 300),
  ]),
  MedClass('Vaccines and immunoglobulins', [
    MedEntry('Tetanus toxoid', 'TT', '0.5 mL', 'injection', 'vaccine', 80),
    MedEntry('Hepatitis B vaccine', 'Engerix-B', '1 mL', 'injection', 'vaccine', 800),
  ]),
];

List<MedEntry> get kMedAllEntries {
  final out = <MedEntry>[];
  for (final c in kMedDirectory) {
    out.addAll(c.meds);
  }
  return out;
}
