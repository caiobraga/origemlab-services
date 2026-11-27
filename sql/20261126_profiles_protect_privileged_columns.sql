-- Impede que o próprio usuário (ou um anônimo, pela policy de INSERT) grave colunas
-- privilegiadas de public.profiles direto pelo PostgREST: is_admin, is_blocked,
-- assinatura/Stripe e referral_code. user_id passa a ser imutável.
-- service_role / postgres (backend, webhooks do Stripe, admin) não são afetados.

create or replace function public.profiles_protect_privileged_columns()
returns trigger
language plpgsql
as $$
declare
  jwt_role text := coalesce(nullif(current_setting('request.jwt.claim.role', true), ''),
                            (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role'));
begin
  if jwt_role is null or jwt_role not in ('anon', 'authenticated') then
    return new;
  end if;

  if tg_op = 'INSERT' then
    new.is_admin := false;
    new.is_blocked := false;
    new.stripe_customer_id := null;
    new.stripe_subscription_id := null;
    new.subscription_status := null;
    new.subscription_plan_key := null;
    new.subscription_price_id := null;
    new.subscription_current_period_end := null;
    return new;
  end if;

  new.user_id := old.user_id;
  new.is_admin := old.is_admin;
  new.is_blocked := old.is_blocked;
  new.referral_code := old.referral_code;
  new.stripe_customer_id := old.stripe_customer_id;
  new.stripe_subscription_id := old.stripe_subscription_id;
  new.subscription_status := old.subscription_status;
  new.subscription_plan_key := old.subscription_plan_key;
  new.subscription_price_id := old.subscription_price_id;
  new.subscription_current_period_end := old.subscription_current_period_end;
  return new;
end;
$$;

drop trigger if exists trigger_profiles_protect_privileged_columns on public.profiles;
create trigger trigger_profiles_protect_privileged_columns
  before insert or update on public.profiles
  for each row execute function public.profiles_protect_privileged_columns();
