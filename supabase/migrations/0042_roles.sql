-- Batch 8 roles (Jinu, 2026-12-20). New enum values must be committed in a
-- migration of their own before any later migration can use them.
--  b2b      Buyer from another state: sees only the "B2B lots" that local
--           dealers post, and quotes on them. Picked at sign-up; GST compulsory.
--  officer  Spices Board / Krishi Bhavan officer: posts official notices,
--           answers farmers' questions. Given only by an admin (by phone).
alter type user_role add value if not exists 'b2b';
alter type user_role add value if not exists 'officer';
