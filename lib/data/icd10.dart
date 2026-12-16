// Curated, hierarchical ICD-10 code set for primary care.
//
// Structure mirrors ICD-10's hierarchy: chapter → category (3-char code) →
// subcategory (4th character). The picker lets the user stop at any level
// (broad category or full subcategory) and also type free text.
//
// NOTE: this is a broad curated set covering the most common GP presentations,
// not the full ~70,000-code ICD-10. The full official list can be dropped into
// `kIcdChapters` later without touching the picker.

class IcdCode {
  final String code; // e.g. "J02" or "J02.0"
  final String title;
  final List<IcdCode> children;
  const IcdCode(this.code, this.title, [this.children = const []]);
  bool get isLeaf => children.isEmpty;
}

class IcdChapter {
  final String title;
  final List<IcdCode> codes;
  const IcdChapter(this.title, this.codes);
}

const List<IcdChapter> kIcdChapters = [
  IcdChapter('Infectious and parasitic diseases (A00-B99)', [
    IcdCode('A09', 'Infectious gastroenteritis and colitis', [
      IcdCode('A09.0', 'Infectious gastroenteritis and colitis, unspecified'),
      IcdCode('A09.9', 'Gastroenteritis and colitis of unspecified origin'),
    ]),
    IcdCode('A15', 'Respiratory tuberculosis', [
      IcdCode('A15.0', 'Tuberculosis of lung'),
      IcdCode('A15.9', 'Respiratory tuberculosis, unspecified'),
    ]),
    IcdCode('B01', 'Varicella (chickenpox)'),
    IcdCode('B02', 'Herpes zoster (shingles)'),
    IcdCode('B07', 'Viral warts'),
    IcdCode('B35', 'Dermatophytosis (ringworm)'),
    IcdCode('B86', 'Scabies'),
  ]),
  IcdChapter('Endocrine, nutritional and metabolic diseases (E00-E90)', [
    IcdCode('E03', 'Hypothyroidism', [
      IcdCode('E03.9', 'Hypothyroidism, unspecified'),
    ]),
    IcdCode('E05', 'Hyperthyroidism'),
    IcdCode('E10', 'Type 1 diabetes mellitus', [
      IcdCode('E10.9', 'Type 1 diabetes mellitus without complications'),
    ]),
    IcdCode('E11', 'Type 2 diabetes mellitus', [
      IcdCode('E11.2', 'Type 2 diabetes mellitus with kidney complications'),
      IcdCode('E11.4', 'Type 2 diabetes mellitus with neurological complications'),
      IcdCode('E11.9', 'Type 2 diabetes mellitus without complications'),
    ]),
    IcdCode('E55', 'Vitamin D deficiency'),
    IcdCode('E66', 'Obesity', [
      IcdCode('E66.9', 'Obesity, unspecified'),
    ]),
    IcdCode('E78', 'Disorders of lipoprotein metabolism (hyperlipidaemia)', [
      IcdCode('E78.0', 'Pure hypercholesterolaemia'),
      IcdCode('E78.5', 'Hyperlipidaemia, unspecified'),
    ]),
    IcdCode('E79', 'Hyperuricaemia / gout'),
    IcdCode('E86', 'Volume depletion (dehydration)'),
  ]),
  IcdChapter('Mental and behavioural disorders (F00-F99)', [
    IcdCode('F32', 'Depressive episode', [
      IcdCode('F32.9', 'Depressive episode, unspecified'),
    ]),
    IcdCode('F33', 'Recurrent depressive disorder'),
    IcdCode('F41', 'Anxiety disorder', [
      IcdCode('F41.1', 'Generalized anxiety disorder'),
      IcdCode('F41.9', 'Anxiety disorder, unspecified'),
    ]),
    IcdCode('F51', 'Insomnia', [
      IcdCode('F51.0', 'Nonorganic insomnia'),
    ]),
    IcdCode('F90', 'Attention-deficit hyperactivity disorder'),
  ]),
  IcdChapter('Diseases of the nervous system (G00-G99)', [
    IcdCode('G40', 'Epilepsy'),
    IcdCode('G43', 'Migraine', [
      IcdCode('G43.0', 'Migraine without aura'),
      IcdCode('G43.1', 'Migraine with aura'),
      IcdCode('G43.9', 'Migraine, unspecified'),
    ]),
    IcdCode('G44', 'Other headache syndromes'),
    IcdCode('G47', 'Sleep disorders'),
    IcdCode('G62', 'Other polyneuropathies'),
  ]),
  IcdChapter('Diseases of the eye and adnexa (H00-H59)', [
    IcdCode('H10', 'Conjunctivitis', [
      IcdCode('H10.0', 'Mucopurulent conjunctivitis'),
      IcdCode('H10.9', 'Conjunctivitis, unspecified'),
    ]),
    IcdCode('H11', 'Other disorders of conjunctiva'),
  ]),
  IcdChapter('Diseases of the ear and mastoid (H60-H95)', [
    IcdCode('H60', 'Otitis externa'),
    IcdCode('H65', 'Nonsuppurative otitis media'),
    IcdCode('H66', 'Suppurative otitis media', [
      IcdCode('H66.0', 'Acute suppurative otitis media'),
      IcdCode('H66.9', 'Otitis media, unspecified'),
    ]),
    IcdCode('H81', 'Disorders of vestibular function (vertigo)'),
    IcdCode('H90', 'Hearing loss'),
  ]),
  IcdChapter('Diseases of the circulatory system (I00-I99)', [
    IcdCode('I10', 'Essential (primary) hypertension'),
    IcdCode('I11', 'Hypertensive heart disease'),
    IcdCode('I20', 'Angina pectoris', [
      IcdCode('I20.0', 'Unstable angina'),
      IcdCode('I20.9', 'Angina pectoris, unspecified'),
    ]),
    IcdCode('I21', 'Acute myocardial infarction', [
      IcdCode('I21.0', 'Acute transmural myocardial infarction of anterior wall'),
      IcdCode('I21.1', 'Acute transmural myocardial infarction of inferior wall'),
      IcdCode('I21.9', 'Acute myocardial infarction, unspecified'),
    ]),
    IcdCode('I25', 'Chronic ischaemic heart disease'),
    IcdCode('I48', 'Atrial fibrillation'),
    IcdCode('I50', 'Heart failure', [
      IcdCode('I50.0', 'Congestive heart failure'),
      IcdCode('I50.9', 'Heart failure, unspecified'),
    ]),
    IcdCode('I63', 'Cerebral infarction (stroke)'),
    IcdCode('I83', 'Varicose veins of lower extremities'),
  ]),
  IcdChapter('Diseases of the respiratory system (J00-J99)', [
    IcdCode('J00', 'Acute nasopharyngitis (common cold)'),
    IcdCode('J01', 'Acute sinusitis', [
      IcdCode('J01.0', 'Acute maxillary sinusitis'),
      IcdCode('J01.1', 'Acute frontal sinusitis'),
      IcdCode('J01.9', 'Acute sinusitis, unspecified'),
    ]),
    IcdCode('J02', 'Acute pharyngitis', [
      IcdCode('J02.0', 'Streptococcal pharyngitis'),
      IcdCode('J02.8', 'Acute pharyngitis due to other specified organisms'),
      IcdCode('J02.9', 'Acute pharyngitis, unspecified'),
    ]),
    IcdCode('J03', 'Acute tonsillitis', [
      IcdCode('J03.0', 'Streptococcal tonsillitis'),
      IcdCode('J03.9', 'Acute tonsillitis, unspecified'),
    ]),
    IcdCode('J04', 'Acute laryngitis and tracheitis'),
    IcdCode('J06', 'Acute upper respiratory infections of multiple sites', [
      IcdCode('J06.9', 'Acute upper respiratory infection, unspecified'),
    ]),
    IcdCode('J15', 'Bacterial pneumonia'),
    IcdCode('J18', 'Pneumonia, organism unspecified', [
      IcdCode('J18.9', 'Pneumonia, unspecified'),
    ]),
    IcdCode('J20', 'Acute bronchitis', [
      IcdCode('J20.9', 'Acute bronchitis, unspecified'),
    ]),
    IcdCode('J30', 'Allergic rhinitis', [
      IcdCode('J30.1', 'Allergic rhinitis due to pollen'),
      IcdCode('J30.4', 'Allergic rhinitis, unspecified'),
    ]),
    IcdCode('J40', 'Bronchitis, not specified as acute or chronic'),
    IcdCode('J42', 'Unspecified chronic bronchitis'),
    IcdCode('J44', 'Chronic obstructive pulmonary disease (COPD)', [
      IcdCode('J44.0', 'COPD with acute lower respiratory infection'),
      IcdCode('J44.1', 'COPD with acute exacerbation'),
      IcdCode('J44.9', 'COPD, unspecified'),
    ]),
    IcdCode('J45', 'Asthma', [
      IcdCode('J45.0', 'Predominantly allergic asthma'),
      IcdCode('J45.9', 'Asthma, unspecified'),
    ]),
    IcdCode('J96', 'Respiratory failure'),
  ]),
  IcdChapter('Diseases of the digestive system (K00-K93)', [
    IcdCode('K02', 'Dental caries'),
    IcdCode('K21', 'Gastro-oesophageal reflux disease (GERD)', [
      IcdCode('K21.0', 'GERD with oesophagitis'),
      IcdCode('K21.9', 'GERD without oesophagitis'),
    ]),
    IcdCode('K25', 'Gastric ulcer'),
    IcdCode('K29', 'Gastritis and duodenitis', [
      IcdCode('K29.1', 'Other acute gastritis'),
      IcdCode('K29.7', 'Gastritis, unspecified'),
    ]),
    IcdCode('K30', 'Functional dyspepsia'),
    IcdCode('K35', 'Acute appendicitis'),
    IcdCode('K37', 'Unspecified appendicitis'),
    IcdCode('K40', 'Inguinal hernia'),
    IcdCode('K56', 'Paralytic ileus and intestinal obstruction'),
    IcdCode('K59', 'Constipation', [
      IcdCode('K59.0', 'Constipation'),
    ]),
    IcdCode('K80', 'Cholelithiasis (gallstones)'),
    IcdCode('K81', 'Cholecystitis'),
    IcdCode('K92', 'Gastrointestinal haemorrhage'),
  ]),
  IcdChapter('Diseases of the skin and subcutaneous tissue (L00-L99)', [
    IcdCode('L01', 'Impetigo'),
    IcdCode('L20', 'Atopic dermatitis (eczema)', [
      IcdCode('L20.9', 'Atopic dermatitis, unspecified'),
    ]),
    IcdCode('L23', 'Allergic contact dermatitis'),
    IcdCode('L29', 'Pruritus'),
    IcdCode('L30', 'Other dermatitis'),
    IcdCode('L40', 'Psoriasis'),
    IcdCode('L50', 'Urticaria (hives)', [
      IcdCode('L50.0', 'Allergic urticaria'),
      IcdCode('L50.9', 'Urticaria, unspecified'),
    ]),
    IcdCode('L70', 'Acne'),
    IcdCode('L89', 'Pressure ulcer'),
  ]),
  IcdChapter('Diseases of the musculoskeletal system (M00-M99)', [
    IcdCode('M06', 'Rheumatoid arthritis'),
    IcdCode('M15', 'Osteoarthritis (polyarthrosis)'),
    IcdCode('M17', 'Osteoarthritis of knee', [
      IcdCode('M17.1', 'Other primary osteoarthritis of knee'),
      IcdCode('M17.9', 'Osteoarthritis of knee, unspecified'),
    ]),
    IcdCode('M19', 'Other osteoarthritis'),
    IcdCode('M25', 'Other joint disorders'),
    IcdCode('M54', 'Dorsalgia (back pain)', [
      IcdCode('M54.2', 'Cervicalgia'),
      IcdCode('M54.5', 'Low back pain'),
    ]),
    IcdCode('M75', 'Shoulder lesions'),
    IcdCode('M79', 'Other soft tissue disorders (myalgia, fibromyalgia)'),
    IcdCode('M86', 'Osteomyelitis'),
  ]),
  IcdChapter('Diseases of the genitourinary system (N00-N99)', [
    IcdCode('N10', 'Acute pyelonephritis'),
    IcdCode('N11', 'Chronic pyelonephritis'),
    IcdCode('N18', 'Chronic kidney disease'),
    IcdCode('N20', 'Calculus of kidney and ureter (kidney stone)'),
    IcdCode('N30', 'Cystitis', [
      IcdCode('N30.0', 'Acute cystitis'),
      IcdCode('N30.9', 'Cystitis, unspecified'),
    ]),
    IcdCode('N39', 'Urinary tract infection, site not specified', [
      IcdCode('N39.0', 'Urinary tract infection, site not specified'),
    ]),
    IcdCode('N40', 'Benign prostatic hyperplasia'),
    IcdCode('N47', 'Redundant prepuce / phimosis'),
    IcdCode('N76', 'Other inflammation of vagina and vulva'),
  ]),
  IcdChapter('Pregnancy, childbirth and the puerperium (O00-O99)', [
    IcdCode('O00', 'Ectopic pregnancy'),
    IcdCode('O80', 'Single spontaneous delivery'),
    IcdCode('O82', 'Single delivery by caesarean section'),
    IcdCode('O10', 'Pre-existing hypertension complicating pregnancy'),
    IcdCode('O13', 'Gestational hypertension'),
    IcdCode('O14', 'Pre-eclampsia'),
    IcdCode('O24', 'Diabetes mellitus in pregnancy'),
  ]),
  IcdChapter('Symptoms, signs and abnormal findings (R00-R99)', [
    IcdCode('R00', 'Abnormalities of heart beat (palpitations)'),
    IcdCode('R05', 'Cough'),
    IcdCode('R06', 'Abnormalities of breathing (dyspnoea)'),
    IcdCode('R07', 'Pain in throat and chest'),
    IcdCode('R10', 'Abdominal and pelvic pain', [
      IcdCode('R10.1', 'Pain localized to upper abdomen'),
      IcdCode('R10.4', 'Other and unspecified abdominal pain'),
    ]),
    IcdCode('R11', 'Nausea and vomiting'),
    IcdCode('R42', 'Dizziness and giddiness'),
    IcdCode('R50', 'Fever of other and unknown origin', [
      IcdCode('R50.9', 'Fever, unspecified'),
    ]),
    IcdCode('R51', 'Headache'),
    IcdCode('R52', 'Pain, not elsewhere classified'),
    IcdCode('R53', 'Malaise and fatigue'),
    IcdCode('R56', 'Convulsions, not elsewhere classified'),
    IcdCode('R63', 'Symptoms concerning food and fluid intake'),
  ]),
  IcdChapter('Injury, poisoning and external causes (S00-T98)', [
    IcdCode('S00', 'Superficial injury of head'),
    IcdCode('S01', 'Open wound of head'),
    IcdCode('S06', 'Intracranial injury'),
    IcdCode('S09', 'Other and unspecified injuries of head'),
    IcdCode('S80', 'Superficial injury of lower leg'),
    IcdCode('S90', 'Superficial injury of ankle and foot'),
    IcdCode('T14', 'Injury of unspecified body region'),
    IcdCode('T78', 'Adverse effects (allergic reaction)'),
  ]),
  IcdChapter('Factors influencing health status (Z00-Z99)', [
    IcdCode('Z00', 'General examination / check-up'),
    IcdCode('Z23', 'Need for immunization'),
    IcdCode('Z30', 'Contraceptive management'),
    IcdCode('Z34', 'Supervision of normal pregnancy'),
    IcdCode('Z71', 'Counselling and advice'),
  ]),
];

/// All codes flattened to `(code, title)` pairs for search.
List<IcdCode> _flatten(List<IcdCode> codes) {
  final out = <IcdCode>[];
  for (final c in codes) {
    out.add(c);
    out.addAll(_flatten(c.children));
  }
  return out;
}

List<IcdCode> get kIcdAllCodes {
  final out = <IcdCode>[];
  for (final ch in kIcdChapters) {
    out.addAll(_flatten(ch.codes));
  }
  return out;
}
