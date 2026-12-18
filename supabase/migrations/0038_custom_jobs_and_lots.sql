-- Batch 5 (19-12-2026).

-- 1. Labour: a job can be "other work" with the planter's own name for it.
insert into labour_work_types (code, names, pay_basis, min_wage, sort) values
  ('other', '{"ml":"മറ്റ് ജോലി (ടൈപ്പ് ചെയ്യുക)","ta":"வேறு வேலை (தட்டச்சு செய்க)","hi":"अन्य काम (लिखें)","en":"Other work (type it)","or":"ଅନ୍ୟ କାମ (ଲେଖନ୍ତୁ)","bn":"অন্য কাজ (লিখুন)"}', 'day', 410, 99)
on conflict (code) do nothing;

alter table labour_jobs add column if not exists custom_work text
  check (custom_work is null or length(trim(custom_work)) between 2 and 60);
