import 'models.dart';

/// One tappable help text. [r] = expected by an authority (green tags), otherwise a tip.
class InfoItem {
  final String t, b;
  final List<String> a;
  final bool r;
  const InfoItem(this.t, this.b, this.a, this.r);
}

const String _note = 'Based on general knowledge of Punjab practice; confirm against the current PHC standards with your compliance adviser.';

const Map<String, InfoItem> kInfo = {
  'queue': InfoItem("Today's queue", "Patients are seen in token order. An amber 'incomplete' tag means details that PHC expects are still missing; open the record to add them whenever convenient.", ['PHC'], false),
  'sync': InfoItem('Saved on this device', 'Everything saves on this device automatically and works without internet. Cloud sync is not connected yet, so use Export all data under Doctor\'s desk, Data and backup, to keep a copy somewhere else.', ['Clinic'], false),
  'find': InfoItem('Search before registering', 'Searching by name, phone, CNIC or MR number prevents duplicate records for the same person.', ['PHC'], true),
  'name': InfoItem('Full name', 'Patient identification is expected on every record. You can still save without it if the patient cannot be identified yet.', ['PHC'], true),
  'father': InfoItem('Father or husband name', 'Commonly recorded in Pakistan to tell apart patients with similar names.', ['PHC'], true),
  'sex': InfoItem('Gender', 'Part of basic patient identification.', ['PHC'], true),
  'age': InfoItem('Age', 'Enter years. Approximate is fine for patients who do not know their date of birth. Under 18 means a guardian should be recorded.', ['PHC'], true),
  'cnic': InfoItem('CNIC', '13-digit national ID, format 12345-1234567-1. Expected for adults; for children record the guardian instead. The app only formats it and checks for duplicates; it never blocks saving.', ['PHC'], true),
  'guard': InfoItem('Guardian (under 18)', "Name and CNIC of the parent or guardian who consents on the child's behalf.", ['PHC'], true),
  'phone': InfoItem('Mobile number', 'Used to contact the patient and to send the prescription by WhatsApp or SMS later.', ['PHC'], true),
  'city': InfoItem('City', "Part of the patient's address record.", ['PHC'], true),
  'visit': InfoItem('Visit type', 'New, follow-up or emergency. Follow-ups can have a different fee rule.', ['Clinic'], false),
  'allergies': InfoItem('Allergies', "Recording allergies (or 'None known') supports safe prescribing. Shown as a red banner on every clinical screen and checked when you add medicines.", ['PHC'], true),
  'chronic': InfoItem('Chronic conditions', 'Helps the doctor see the background at a glance.', ['Clinic'], false),
  'emg': InfoItem('Emergency contact', 'Someone to call if the patient becomes unwell in the clinic.', ['Clinic'], false),
  'consent': InfoItem('Consent', 'Informed consent to treatment and to keeping the record is expected. In the real app the time of consent is stored and a signature can be captured.', ['PHC'], true),
  'check': InfoItem('Completeness checklist', 'Shows which details PHC expects on a patient record. Nothing here blocks you; fill what you have now and complete the rest later. $_note', ['PHC'], true),
  'vitals': InfoItem('Vitals', 'Record who entered them and when. Staff can enter them at the queue, and the doctor can correct them; edits keep history. Out-of-range values turn red as a prompt, not a diagnosis.', ['PHC'], true),
  'bmi': InfoItem('BMI', 'Calculated automatically from weight and height.', ['Clinic'], false),
  'cc': InfoItem('Chief complaint', "The reason for the visit, in the patient's words or as chips. Expected in every consultation note.", ['PHC'], true),
  'hpi': InfoItem('History of present illness', 'Free text. Templates per complaint can be added later.', ['PHC'], true),
  'exam': InfoItem('Examination', 'Findings from examination. Quick templates (chest, abdomen, throat) are planned.', ['PHC'], true),
  'dx': InfoItem('Diagnosis', 'A provisional or final diagnosis is expected on the note. Add an ICD-10 code by browsing or searching (it keeps records standardised for reporting and research), or just type free text. Pick as much or as little code detail as you need; you can sign without a diagnosis and the app will only remind you.', ['PHC'], true),
  'inv': InfoItem('Investigations', 'Lab or imaging requested. A request slip prints from here in the full app.', ['PHC'], true),
  'advice': InfoItem('Advice and follow-up', 'Instructions for the patient and a follow-up date. The date will feed the appointments module.', ['Clinic'], false),
  'sign': InfoItem('Sign-off', 'Locks the note with time and doctor name. Later changes are saved as addenda so the original stays intact.', ['PHC'], true),
  'drug': InfoItem('Medicine', 'Prescribe by generic name; brand shown beside it. Controlled drugs will be flagged. Demo list only.', ['DRAP', 'PHC'], true),
  'dose': InfoItem('Dose, days, instructions', 'Dose pattern such as 1+0+1 means morning + afternoon + night. Quantity is calculated for you.', ['PHC'], true),
  'source': InfoItem('Internal dispensary or external pharmacy', 'Internal medicines are handed over at the clinic counter and added to the bill. External ones are listed separately on the prescription for the patient to buy outside. The default comes from the formulary; change it per line.', ['Clinic'], false),
  'safety': InfoItem('Safety checks', 'The app compares the medicine with recorded allergies and warns about duplicates. Warnings never block; the doctor decides.', ['PHC', 'DRAP'], true),
  'header': InfoItem('Prescription header', "The doctor's PMDC registration number and qualification, and the clinic's PHC licence number, should appear on every prescription, along with date, patient name and signature.", ['PMDC', 'PHC'], true),
  'split': InfoItem('Two sections on the prescription', "'From our dispensary' is listed first and 'Buy from external pharmacy' below, so patients know what to collect at the counter and what to buy outside.", ['Clinic'], false),
  'fmt': InfoItem('Print formats', 'Same content for thermal roll (80 mm; 58 mm planned) and A4 / PDF. Direct printer connection depends on the printer model, which is still to be confirmed.', ['Clinic'], false),
  'items': InfoItem('Bill items', 'The initial fee is added at registration. Internal-dispensary medicines arrive from the prescription. Add procedures at the end of the visit. External medicines are never billed here.', ['PHC'], true),
  'disc': InfoItem('Discounts', 'Add a reason for transparency. Without a reason the app still saves, and shows a reminder.', ['PHC'], true),
  'pay': InfoItem('Payments and receipts', "Records the payment method and amount only; the app does not move money. Receipts carry the clinic's NTN and a sequential number. Whether FBR or the Punjab Revenue Authority applies depends on the clinic's tax registration; ask the accountant.", ['FBR', 'PHC'], true),
  'due': InfoItem('Balance due', "If the patient leaves with a balance, the bill closes and keeps the balance as 'due' so it can be collected later.", ['Clinic'], false),
  'setup': InfoItem('Clinic setup', 'Choose which services this clinic offers. Turning a service on adds its screens, forms, staff roles and PHC checklists. Turning it off only hides them; every record already saved is kept.', ['PHC', 'Clinic'], true),
  'ready': InfoItem('Readiness checklist', 'A reminder list of licence, staff and equipment items for each stage. It never blocks you. Tick items as they are done. The licence for a service should be in place before the service starts.', ['PHC'], true),
  'creds': InfoItem('Credentials and expiry', 'Keep registration and licence expiry dates here (PMDC, PHC, PNMC for LHVs). The app flags dates that are close or past.', ['PMDC', 'PHC'], true),
  'lhvmode': InfoItem('LHV prescribing mode', 'Prescribing rights of LHVs are legally unsettled, so the doctor decides. Protocol only: LHV picks from a doctor-approved list. Draft: any medicine, valid only after the doctor co-signs. Off: no LHV prescribing. In every mode the doctor co-signs. Confirm the current rule with PNMC.', ['PHC', 'Clinic'], true),
  'lhvAccess': InfoItem('LHV access rules', 'An LHV sees maternity, postnatal and family-planning records and the history of patients she has an open visit with. She cannot edit signed notes, billing totals, prices or stock, or delete records. Her actions are logged. The doctor can change her prescribing mode in Setup.', ['PHC', 'Clinic'], true),
  'booking': InfoItem('Antenatal booking', 'Registers the pregnancy with the first day of the last period. The expected delivery date follows automatically.', ['PHC'], true),
  'edd': InfoItem('Expected delivery date', "Calculated as 280 days from the last menstrual period (Naegele's rule). Ultrasound dating can override it later.", ['Clinic'], false),
  'anc': InfoItem('Antenatal visits', 'WHO recommends at least eight antenatal contacts, the first in the first trimester. Each visit records BP, weight, fundal height, fetal heart, haemoglobin, urine protein, tetanus and iron and folic acid.', ['PHC'], true),
  'danger': InfoItem('Danger signs', 'Severe headache or blurred vision, bleeding, reduced fetal movement, swelling, fever, leaking fluid, convulsions, or BP of 140/90 or higher. The app shows an alert; the doctor decides on referral.', ['PHC'], true),
  'partograph': InfoItem('Partograph', 'A labour chart recording cervix dilatation, fetal heart rate, contractions and BP over time. Expected for every labour in a maternity setting.', ['PHC'], true),
  'delrec': InfoItem('Delivery record', 'Mode, time, third stage, blood loss, perineal condition and newborn details. Feeds the delivery register and birth notification.', ['PHC'], true),
  'third': InfoItem('Third stage of labour', 'An oxytocic after birth and checking the placenta help prevent bleeding. Both are WHO emergency obstetric care functions.', ['PHC'], true),
  'pnc': InfoItem('Postnatal care', 'WHO suggests checks within 24 hours, on day 3, between days 7 and 14, and at 6 weeks for mother and baby.', ['PHC'], true),
  'fp': InfoItem('Family planning', 'Record the method, counselling, batch number and follow-up date. Contraceptives given from the dispensary are stocked and logged like other medicines.', ['PHC', 'DRAP'], true),
  'chk': InfoItem('General checkup by LHV', 'Vitals and simple complaints. The LHV can send the case to the doctor, who reviews and prescribes.', ['Clinic'], false),
  'ward': InfoItem('Ward beds', 'Two observation beds. Record who is admitted and when, add nursing notes, and discharge. Admission and discharge times are expected for any bed stay.', ['PHC'], true),
  'ops': InfoItem('Operation list', 'Surgery is listed with surgeon, anaesthetist, consent and a safety checklist. Offer surgery only with the matching PHC licence and qualified staff.', ['PHC'], true),
  'consentOp': InfoItem('Operation consent', 'Written, informed consent for the operation and anaesthesia is expected before any surgery.', ['PHC'], true),
  'safesurg': InfoItem('Surgical safety checklist', 'Three pauses: before anaesthesia (sign in), before incision (time out), before leaving theatre (sign out). Based on the WHO Surgical Safety Checklist.', ['PHC'], true),
  'cosign': InfoItem('Doctor co-signature', "Medicines entered by an LHV stay marked 'awaiting doctor co-sign' on the prescription until the doctor confirms them.", ['PHC'], true),
  'newborn': InfoItem('Newborn record', 'Sex, weight and Apgar scores at 1 and 5 minutes. Feeds the newborn record and immunisation start.', ['PHC'], true),
  'disp': InfoItem('Dispensary', 'One place for the medicine list, stock and batch checks. The dispenser adds and receives; the doctor approves and decides what is running.', ['DRAP', 'Clinic'], false),
  'drugdir': InfoItem('Clinic drug list', "Your clinic's medicines, synced to every device. Each entry starts from the central directory (generic, brand, strength, form) and adds your price, source and stock.", ['DRAP', 'Clinic'], false),
  'running': InfoItem('Running or not running', 'Not running hides a medicine from prescribing and the ward. Old prescriptions and bills keep showing it. Only the doctor can change this.', ['Clinic'], false),
  'pending': InfoItem('Waiting for doctor approval', 'Medicines added by the dispenser stay pending until the doctor approves them, so nothing unreviewed reaches a prescription.', ['Clinic'], false),
  'central': InfoItem('Central directory', "A shared list kept in the cloud for all clinics, seeded from DRAP's public registered-drug list. DRAP says its list is provisional and may have errors, so confirm each entry you adopt. The entries here are samples only.", ['DRAP'], false),
  'batch': InfoItem('Stock batches and checks', "Record each delivery by batch with expiry. The checkboxes record what staff did: licensed supplier invoice, DRAP-registered product, batch compared with current alerts, and a DTL or drug inspector report where one exists. Ticking a box is a record; it does not replace an inspector's instructions.", ['DRAP', 'Clinic'], false),
  'alerts': InfoItem('Recall and DTL alerts', 'When the Drug Control authority or a drug inspector declares a batch substandard or spurious, enter the notice here. Any matching batch is quarantined: it cannot be prescribed or dispensed, and stock is shown as zero until the doctor decides what to do.', ['DRAP', 'Clinic'], false),
  'wardchart': InfoItem('Ward chart', 'One admission holds the medicine orders, doses given, observations, charges, advances and the discharge summary. The bill updates as doses are given.', ['PHC', 'Clinic'], false),
  'mar': InfoItem('Orders and doses given', 'Order a medicine with dose, route and frequency; the nurse records each dose given with the time. Dispensary medicines reduce stock and are billed per dose given. External medicines are for the family to buy and are not billed.', ['PHC', 'Clinic'], false),
  'wardbill': InfoItem('Ward bill', 'Bed and nursing are charged per day (placeholder rates in this demo, change them in Clinic and tariff). Advances are deducted. Discharge with a balance due is allowed and recorded as due.', ['FBR', 'Clinic'], false),
  'discharge': InfoItem('Discharge summary', 'Diagnosis, what was done, condition at discharge, advice and follow-up. Patients and PHC inspectors expect a written summary for every admission.', ['PHC'], true),
  'insights': InfoItem("Doctor's insights", 'Visible to the doctor only (and an admin if the doctor allows it in Setup). Shows how the practice is running and supports research. Figures marked sample are illustrative.', ['Clinic'], false),
  'export': InfoItem('Research export', 'By default names, phone numbers and CNICs are removed and age is shown in bands. Pakistan has no enacted comprehensive data protection law yet, but the draft law would require purpose and consent, so every export is logged with its purpose.', ['Clinic'], false),
  'merge': InfoItem('Merge duplicate records', 'Nothing is mandatory at registration, so duplicates will appear. Merging keeps one record, lets you choose which value to keep per field, keeps all phone numbers, and moves visits and prescriptions across. The other record is archived and the merge can be undone.', ['PHC', 'Clinic'], false),
  'mgfield': InfoItem('Choose what to keep', 'Where the two records disagree, tick the value that is right. If only one has a value, it is kept automatically.', ['Clinic'], false),
  'pfmt': InfoItem('Print defaults', 'Pick the usual format for each document. You can still switch between thermal and A4 in any preview.', ['Clinic'], false),
  'tags': InfoItem('Tags', 'Tags are labels such as chronic, child or antenatal that are added automatically from the record. Pick several to narrow a list to patients who have all of them.', ['Clinic'], false),
  'appts': InfoItem('Appointments', "Book a time, check the patient in when they arrive, and they join today's queue. Walk-ins without a record are registered from just a name and phone number.", ['Clinic'], false),
  'profile': InfoItem('Patient profile', 'Everything about one patient in one place: past visits, lab and imaging results, scanned files and letters. PHC expects records to be retrievable on request.', ['PHC'], true),
  'labs': InfoItem('Labs and imaging', 'Order a test, choose in-house or outside, and enter the result when it comes back. In-house tests are added to the bill automatically.', ['PHC', 'Clinic'], false),
  'files': InfoItem('Attachments', 'Keep outside reports, scans, referral papers and signed consent forms with the record. Add the file name and type here.', ['PHC'], true),
  'letters': InfoItem('Letters and certificates', "Medical certificates, sick leave and referral letters on your letterhead, printable on thermal or A4. Each is saved to the patient's history.", ['PMDC', 'Clinic'], false),
  'reports': InfoItem('Report builder', 'Pick a list, add filters and tags, choose how to sort and group it, then save it or export it. Start from a ready-made report or build your own.', ['Clinic'], false),
  'dayclose': InfoItem('Day close', 'Count the cash at the end of the day and compare it with what the system expects. Daily records help with FBR and your own accounts.', ['FBR', 'Clinic'], false),
  'staff': InfoItem('Staff and access', "Each person's role decides what they can open, and their actions are recorded in the activity log.", ['PHC', 'Clinic'], true),
  'clinicprof': InfoItem('Clinic profile and tariff', 'These details appear on every printout. PMDC and PHC licence numbers and the NTN are normally shown on prescriptions and receipts.', ['PMDC', 'PHC', 'FBR'], true),
  'backup': InfoItem('Data and backup', 'Data saves on this device first. Use Export all data to keep a backup copy, and Restore to bring one back. Updates only add to the database, so nothing is lost when the app is upgraded.', ['Clinic'], false),
  'printchoice': InfoItem('What to print', 'Print the prescription alone, the bill alone, or both combined into one slip with a single list and one total. Choose the usual combination in Doctor\'s desk, Services.', ['Clinic'], false),
};

const Map<String, String> kPackMat = {
  'consent': 'Also keep written consent for delivery and for any operation.',
  'vitals': 'Record BP at every antenatal and postnatal contact; 140/90 or higher is a danger sign.',
  'queue': 'A woman in labour should be seen at once, not in token order.',
  'dx': 'Record pregnancy status and any obstetric risk factor.',
  'sign': 'Obstetric emergencies need a referral note: reason, vitals and drugs given.',
  'allergies': 'Also record previous obstetric complications and blood group.',
};

// ----------------------------------------------------------------------- lists

const List<String> kComplaints = ['Fever', 'Cough', 'Sore throat', 'Diarrhoea', 'Vomiting', 'Abdominal pain', 'Headache', 'Body ache', 'Shortness of breath', 'Rash'];

/// Vitals fields: key, label, unit.
const List<List<String>> kVitals = [
  ['sys', 'BP systolic', 'mmHg'],
  ['dia', 'BP diastolic', 'mmHg'],
  ['pulse', 'Pulse', '/min'],
  ['temp', 'Temp', '°C'],
  ['rr', 'Resp. rate', '/min'],
  ['spo2', 'SpO2', '%'],
  ['wt', 'Weight', 'kg'],
  ['ht', 'Height', 'cm'],
];

const List<String> kDosePatterns = ['1+0+0', '0+0+1', '1+0+1', '1+1+1', '1+1+1+1', '2+0+2', '1+0+0 (stat)'];
const List<String> kInstructions = ['After meals', 'Before meals', 'Before breakfast', 'At night', 'If needed'];
const List<String> kCities = ['Lahore', 'Kasur', 'Sheikhupura', 'Faisalabad', 'Other'];
const List<String> kPayMethods = ['Cash', 'JazzCash', 'Easypaisa', 'Bank transfer', 'Card'];
const List<String> kWardPayMethods = ['Cash', 'JazzCash', 'Easypaisa', 'Card'];

const List<String> kDanger = [
  'Severe headache or blurred vision',
  'Vaginal bleeding',
  'Reduced fetal movement',
  'Swelling of face or hands',
  'Fever',
  'Leaking fluid',
  'Convulsions',
];

const List<String> kFpMethods = ['Pill', 'Injectable', 'IUCD', 'Implant', 'Condom', 'Counselling only'];
const List<String> kRoutes = ['Oral', 'IM', 'IV', 'SC', 'Topical'];
const List<String> kFreqs = ['Stat', '6-hourly', '8-hourly', '12-hourly', 'Daily'];

/// Lab and imaging tests: name, price.
const List<List<Object>> kLab = [
  ['CBC', 600],
  ['Random blood sugar', 150],
  ['HbA1c', 1200],
  ['Urine R/E', 250],
  ['LFT', 1500],
  ['RFT', 1200],
  ['Lipid profile', 1800],
  ['Widal', 500],
  ['HBsAg', 700],
  ['Anti-HCV', 900],
  ['Pregnancy test', 200],
  ['USG abdomen / pelvis', 2000],
  ['USG obstetric', 1500],
  ['X-ray chest', 1200],
  ['ECG', 500],
];

const List<CentralDrug> kCentral = [
  CentralDrug('Ibuprofen', 'Brufen', '400 mg tablet', 'Sample Pharma', 6),
  CentralDrug('Ciprofloxacin', 'Ciproxin', '500 mg tablet', 'Sample Pharma', 35),
  CentralDrug('Loratadine', 'Clarityn', '10 mg tablet', 'Sample Pharma', 10),
  CentralDrug('Domperidone', 'Motilium', '10 mg tablet', 'Sample Pharma', 8),
  CentralDrug('Ranitidine', 'Zantac', '150 mg tablet', 'Sample Pharma', 5),
  CentralDrug('Cefixime', 'Cefspan', '400 mg capsule', 'Sample Pharma', 95),
  CentralDrug('Ondansetron', 'Zofran', '4 mg / 2 mL inj.', 'Sample Pharma', 70),
  CentralDrug('Normal saline', 'NS', '500 mL drip', 'Sample Pharma', 140),
  CentralDrug('Metronidazole', 'Flagyl', '400 mg tablet', 'Sample Pharma', 7),
  CentralDrug('Hyoscine butylbromide', 'Buscopan', '10 mg tablet', 'Sample Pharma', 12),
];

const Map<String, List<String>> kReady = {
  'opd': ['PHC GP clinic licence in place', 'Doctor PMDC registration displayed', 'Dispensary register for scheduled drugs started', 'Sharps and waste handling in place'],
  'mat': [
    'PHC maternity licence applied for or held',
    'PNMC-registered LHV or midwife on every delivery shift',
    'Lady doctor or gynaecologist on call',
    '2 beds, labour room, ultrasound, suction machine',
    'Newborn resuscitation set, oxygen, warmer',
    'Emergency drugs with expiry tracking',
    'Autoclave and instrument sets',
    'Backup power and water',
    'Referral transport arrangement',
  ],
  'surg': [
    'Matching PHC licence for surgery',
    'Operation theatre and anaesthesia machine',
    'Gynaecologist and anaesthetist credentials on file',
    'Blood availability arrangement',
    'Consent forms and safety checklist in use',
    'Recovery and monitoring space',
  ],
};

// Drug class → allergy keywords a patient might record (matched case-insensitively).
const Map<String, List<String>> kAllergyKeywords = {
  'penicillin': ['penicillin', 'amoxicillin', 'amoxil', 'ampicillin', 'augmentin'],
  'nsaid': ['nsaid', 'ibuprofen', 'diclofenac', 'brufen', 'aspirin', 'naproxen', 'voltral'],
  'antihistamine': ['antihistamine', 'cetirizine', 'loratadine', 'zyrtec'],
  'macrolide': ['azithromycin', 'erythromycin', 'clarithromycin', 'zithromax'],
  'beta2': ['salbutamol', 'ventolin', 'albuterol'],
  'sulfa': ['sulfa', 'sulpha', 'co-trimoxazole', 'septrin'],
};

/// Pairs of drug classes with a known interaction (both classes must be present).
/// Keys are "classA|classB" (order-independent look-up is handled in the checker).
const Map<String, String> kInteractions = {
  'nsaid|acei': 'NSAID can blunt the effect of ACE inhibitors and stress the kidneys.',
  'nsaid|arb': 'NSAID can blunt the effect of ARBs and stress the kidneys.',
  'nsaid|warfarin': 'NSAID increases bleeding risk when taken with warfarin.',
  'nsaid|ssri': 'NSAID plus an SSRI increases bleeding risk.',
  'macrolide|statin': 'Macrolides can raise statin levels and increase muscle-injury risk.',
  'penicillin|macrolide': 'Two antibiotics together — confirm the combination is intended.',
};

List<Drug> seedDrugs() => [
      Drug(id: 'd1', g: 'Paracetamol', br: 'Panadol', st: '500 mg', price: 3, src: 'int', stock: 240, cls: 'para', maxDay: 8),
      Drug(id: 'd2', g: 'Amoxicillin', br: 'Amoxil', st: '500 mg', price: 25, src: 'int', stock: 90, pen: true, cls: 'penicillin', maxDay: 3),
      Drug(id: 'd3', g: 'Cetirizine', br: 'Zyrtec', st: '10 mg', price: 8, src: 'int', stock: 150, cls: 'antihistamine', maxDay: 1),
      Drug(id: 'd4', g: 'Oral rehydration salts', br: 'ORS', st: '1 sachet', price: 40, src: 'int', stock: 60, cls: 'ors'),
      Drug(id: 'd5', g: 'Diclofenac', br: 'Voltral', st: '75 mg / 3 mL inj.', price: 60, src: 'int', stock: 25, cls: 'nsaid', maxDay: 3),
      Drug(id: 'd6', g: 'Omeprazole', br: 'Risek', st: '20 mg', price: 15, src: 'ext', cls: 'ppi', maxDay: 2),
      Drug(id: 'd7', g: 'Azithromycin', br: 'Zithromax', st: '500 mg', price: 120, src: 'ext', cls: 'macrolide', maxDay: 1),
      Drug(id: 'd8', g: 'Amlodipine', br: 'Norvasc', st: '5 mg', price: 12, src: 'ext', cls: 'ccb', maxDay: 1),
      Drug(id: 'd9', g: 'Metformin', br: 'Glucophage', st: '500 mg', price: 6, src: 'ext', cls: 'metformin', maxDay: 3),
      Drug(id: 'd10', g: 'Salbutamol', br: 'Ventolin', st: '100 mcg inhaler', price: 450, src: 'ext', cls: 'beta2', maxDay: 4),
      Drug(id: 'd11', g: 'Iron + folic acid', br: 'Ferrous fumarate', st: '60 mg + 400 mcg', price: 5, src: 'int', stock: 300, proto: true, cls: 'iron', maxDay: 1),
      Drug(id: 'd12', g: 'Calcium carbonate', br: 'Caltrate', st: '500 mg', price: 7, src: 'int', stock: 200, proto: true, cls: 'calcium', maxDay: 2),
      Drug(id: 'd13', g: 'Tetanus toxoid', br: 'TT', st: '0.5 mL inj.', price: 80, src: 'int', stock: 40, proto: true, cls: 'vaccine'),
      Drug(id: 'd14', g: 'Oxytocin', br: 'Syntocinon', st: '10 IU inj.', price: 120, src: 'int', stock: 20, proto: true, cls: 'oxytocin'),
      Drug(id: 'd15', g: 'Combined oral contraceptive', br: 'Nordette', st: '1 cycle', price: 150, src: 'int', stock: 60, proto: true, cls: 'coc', maxDay: 1),
      Drug(id: 'd16', g: 'Medroxyprogesterone', br: 'Depo-Provera', st: '150 mg inj.', price: 300, src: 'int', stock: 30, proto: true, cls: 'progestin'),
    ];

List<ProcItem> seedProcs() => [ProcItem('Injection administration', 200), ProcItem('Dressing', 300), ProcItem('Nebulisation', 400), ProcItem('ECG', 500)];
