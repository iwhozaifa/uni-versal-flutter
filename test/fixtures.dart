import 'package:universal/modules/data_backend/models/program.dart';
import 'package:universal/modules/data_backend/models/university.dart';

const nust = University(
  id: 'u1',
  name: 'National University of Sciences and Technology',
  city: City.islamabad,
  sector: 'Public',
  address: 'H-12',
  website: 'nust.edu.pk',
  programCount: 61,
  minFeeUg: 195000,
);

final bscs = Program(
  id: 'p1',
  universityId: nust.id,
  name: 'BS Computer Science',
  level: Level.ug,
  eligibility: 'At least 60% marks in FSc Pre-Engineering or ICS.',
  curriculum: const ['Programming Fundamentals', 'Discrete Structures'],
  feePerSemester: 195000,
  feeRaw: 'Rs 13,000 per credit hour',
  admissionOpen: DateTime(2026, 6, 1),
  admissionDeadline: DateTime(2026, 6, 30),
  universityName: nust.name,
);
