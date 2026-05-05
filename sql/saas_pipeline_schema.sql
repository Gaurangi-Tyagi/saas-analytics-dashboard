--
-- PostgreSQL database dump
--

\restrict b9f6wb0ZagqrU0aiY4R67WbQ7R0SZKam60brTgWAmAolnKvZXyZBFhzJyKdxKVO

-- Dumped from database version 17.9
-- Dumped by pg_dump version 17.9

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: dim_accounts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.dim_accounts (
    account_id text,
    account_name text,
    industry text,
    country text,
    signup_date date,
    referral_source text,
    plan_tier text,
    seats integer,
    is_trial boolean,
    churn_flag boolean
);


ALTER TABLE public.dim_accounts OWNER TO postgres;

--
-- Name: fact_subscriptions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.fact_subscriptions (
    subscription_id text,
    account_id text,
    start_date date,
    end_date date,
    plan_tier text,
    seats integer,
    mrr_amount numeric,
    arr_amount numeric,
    is_trial boolean,
    upgrade_flag boolean,
    downgrade_flag boolean,
    churn_flag boolean,
    billing_frequency text,
    auto_renew_flag boolean
);


ALTER TABLE public.fact_subscriptions OWNER TO postgres;

--
-- Name: cohort_retention; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.cohort_retention AS
 WITH cohorts AS (
         SELECT dim_accounts.account_id,
            date_trunc('month'::text, (dim_accounts.signup_date)::timestamp with time zone) AS cohort_month
           FROM public.dim_accounts
        ), first_subscription AS (
         SELECT fact_subscriptions.account_id,
            min(fact_subscriptions.start_date) AS start_date,
            max(fact_subscriptions.end_date) AS end_date
           FROM public.fact_subscriptions
          GROUP BY fact_subscriptions.account_id
        ), months AS (
         SELECT generate_series(( SELECT min(date_trunc('month'::text, (dim_accounts.signup_date)::timestamp with time zone)) AS min
                   FROM public.dim_accounts), ( SELECT max(date_trunc('month'::text, (COALESCE(fact_subscriptions.end_date, CURRENT_DATE))::timestamp with time zone)) AS max
                   FROM public.fact_subscriptions), '1 mon'::interval) AS activity_month
        ), cohort_activity AS (
         SELECT c.account_id,
            c.cohort_month,
            m.activity_month
           FROM (cohorts c
             CROSS JOIN months m)
          WHERE (m.activity_month >= c.cohort_month)
        ), active_accounts AS (
         SELECT ca.cohort_month,
            ca.activity_month,
            ca.account_id
           FROM (cohort_activity ca
             JOIN first_subscription s ON ((ca.account_id = s.account_id)))
          WHERE ((ca.activity_month >= date_trunc('month'::text, (s.start_date)::timestamp with time zone)) AND ((ca.activity_month <= date_trunc('month'::text, (s.end_date)::timestamp with time zone)) OR (s.end_date IS NULL)))
        ), cohort_size AS (
         SELECT cohorts.cohort_month,
            count(DISTINCT cohorts.account_id) AS cohort_size
           FROM cohorts
          GROUP BY cohorts.cohort_month
        )
 SELECT aa.cohort_month,
    (((EXTRACT(year FROM aa.activity_month) - EXTRACT(year FROM aa.cohort_month)) * (12)::numeric) + (EXTRACT(month FROM aa.activity_month) - EXTRACT(month FROM aa.cohort_month))) AS months_since_signup,
    count(DISTINCT aa.account_id) AS active_accounts,
    cs.cohort_size,
    ((count(DISTINCT aa.account_id))::numeric / (cs.cohort_size)::numeric) AS retention_rate
   FROM (active_accounts aa
     JOIN cohort_size cs ON ((aa.cohort_month = cs.cohort_month)))
  GROUP BY aa.cohort_month, (((EXTRACT(year FROM aa.activity_month) - EXTRACT(year FROM aa.cohort_month)) * (12)::numeric) + (EXTRACT(month FROM aa.activity_month) - EXTRACT(month FROM aa.cohort_month))), cs.cohort_size
  ORDER BY aa.cohort_month, (((EXTRACT(year FROM aa.activity_month) - EXTRACT(year FROM aa.cohort_month)) * (12)::numeric) + (EXTRACT(month FROM aa.activity_month) - EXTRACT(month FROM aa.cohort_month)));


ALTER VIEW public.cohort_retention OWNER TO postgres;

--
-- Name: cohort_retention_base; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.cohort_retention_base AS
 WITH months AS (
         SELECT generate_series(date_trunc('month'::text, (( SELECT min(fact_subscriptions.start_date) AS min
                   FROM public.fact_subscriptions))::timestamp with time zone), date_trunc('month'::text, (( SELECT max(COALESCE(fact_subscriptions.end_date, CURRENT_DATE)) AS max
                   FROM public.fact_subscriptions))::timestamp with time zone), '1 mon'::interval) AS activity_month
        ), active_accounts AS (
         SELECT m.activity_month,
            s.account_id
           FROM (months m
             CROSS JOIN public.fact_subscriptions s)
          WHERE ((m.activity_month >= date_trunc('month'::text, (s.start_date)::timestamp with time zone)) AND ((m.activity_month <= s.end_date) OR (s.end_date IS NULL)))
        )
 SELECT date_trunc('month'::text, (a.signup_date)::timestamp with time zone) AS cohort_month,
    aa.activity_month,
    count(DISTINCT aa.account_id) AS active_accounts
   FROM (active_accounts aa
     JOIN public.dim_accounts a ON ((aa.account_id = a.account_id)))
  GROUP BY (date_trunc('month'::text, (a.signup_date)::timestamp with time zone)), aa.activity_month
  ORDER BY (date_trunc('month'::text, (a.signup_date)::timestamp with time zone)), aa.activity_month;


ALTER VIEW public.cohort_retention_base OWNER TO postgres;

--
-- Name: fact_churn_events; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.fact_churn_events (
    churn_event_id text,
    account_id text,
    churn_date date,
    reason_code text,
    refund_amount_usd numeric,
    preceding_upgrade_flag boolean,
    preceding_downgrade_flag boolean,
    is_reactivation boolean,
    feedback_text text
);


ALTER TABLE public.fact_churn_events OWNER TO postgres;

--
-- Name: fact_feature_usage; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.fact_feature_usage (
    usage_event_id bigint,
    usage_id text,
    subscription_id text,
    usage_date date,
    feature_name text,
    usage_count integer,
    usage_duration_secs integer,
    error_count integer,
    is_beta_feature boolean
);


ALTER TABLE public.fact_feature_usage OWNER TO postgres;

--
-- Name: fact_support_tickets; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.fact_support_tickets (
    ticket_id text,
    account_id text,
    submitted_at timestamp without time zone,
    closed_at timestamp without time zone,
    resolution_time_hours numeric,
    priority text,
    first_response_time_minutes integer,
    satisfaction_score integer,
    escalation_flag boolean
);


ALTER TABLE public.fact_support_tickets OWNER TO postgres;

--
-- Name: monthly_active_mrr; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.monthly_active_mrr AS
 SELECT m.month,
    sum(s.mrr_amount) AS active_mrr
   FROM (( SELECT generate_series(date_trunc('month'::text, (( SELECT min(fact_subscriptions.start_date) AS min
                   FROM public.fact_subscriptions))::timestamp with time zone), date_trunc('month'::text, (( SELECT max(COALESCE(fact_subscriptions.end_date, CURRENT_DATE)) AS max
                   FROM public.fact_subscriptions))::timestamp with time zone), '1 mon'::interval) AS month) m
     CROSS JOIN public.fact_subscriptions s)
  WHERE ((m.month >= date_trunc('month'::text, (s.start_date)::timestamp with time zone)) AND ((m.month <= s.end_date) OR (s.end_date IS NULL)))
  GROUP BY m.month
  ORDER BY m.month;


ALTER VIEW public.monthly_active_mrr OWNER TO postgres;

--
-- Name: monthly_active_subscriptions; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.monthly_active_subscriptions AS
 SELECT m.month,
    count(*) AS active_subscriptions
   FROM (( SELECT generate_series(date_trunc('month'::text, (( SELECT min(fact_subscriptions.start_date) AS min
                   FROM public.fact_subscriptions))::timestamp with time zone), date_trunc('month'::text, (( SELECT max(COALESCE(fact_subscriptions.end_date, CURRENT_DATE)) AS max
                   FROM public.fact_subscriptions))::timestamp with time zone), '1 mon'::interval) AS month) m
     CROSS JOIN public.fact_subscriptions s)
  WHERE ((m.month >= date_trunc('month'::text, (s.start_date)::timestamp with time zone)) AND ((m.month <= s.end_date) OR (s.end_date IS NULL)))
  GROUP BY m.month
  ORDER BY m.month;


ALTER VIEW public.monthly_active_subscriptions OWNER TO postgres;

--
-- Name: monthly_churn_rate; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.monthly_churn_rate AS
 WITH months AS (
         SELECT generate_series(date_trunc('month'::text, (( SELECT min(fact_subscriptions.start_date) AS min
                   FROM public.fact_subscriptions))::timestamp with time zone), date_trunc('month'::text, (( SELECT max(COALESCE(fact_subscriptions.end_date, CURRENT_DATE)) AS max
                   FROM public.fact_subscriptions))::timestamp with time zone), '1 mon'::interval) AS month
        ), active_accounts AS (
         SELECT m.month,
            count(DISTINCT s.account_id) AS active_accounts
           FROM (months m
             CROSS JOIN public.fact_subscriptions s)
          WHERE ((m.month >= date_trunc('month'::text, (s.start_date)::timestamp with time zone)) AND ((m.month <= s.end_date) OR (s.end_date IS NULL)))
          GROUP BY m.month
        ), churned_accounts AS (
         SELECT date_trunc('month'::text, (fact_churn_events.churn_date)::timestamp with time zone) AS month,
            count(*) AS churned_accounts
           FROM public.fact_churn_events
          GROUP BY (date_trunc('month'::text, (fact_churn_events.churn_date)::timestamp with time zone))
        )
 SELECT a.month,
    a.active_accounts,
    COALESCE(c.churned_accounts, (0)::bigint) AS churned_accounts,
    ((COALESCE(c.churned_accounts, (0)::bigint))::numeric / (a.active_accounts)::numeric) AS churn_rate
   FROM (active_accounts a
     LEFT JOIN churned_accounts c ON ((a.month = c.month)))
  ORDER BY a.month;


ALTER VIEW public.monthly_churn_rate OWNER TO postgres;

--
-- Name: monthly_revenue_summary; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.monthly_revenue_summary (
    revenue_month date,
    total_subscriptions bigint,
    total_accounts bigint,
    total_mrr numeric,
    total_arr numeric,
    avg_mrr_per_subscription numeric
);


ALTER TABLE public.monthly_revenue_summary OWNER TO postgres;

--
-- Name: raw_accounts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.raw_accounts (
    account_id text,
    account_name text,
    industry text,
    country text,
    signup_date date,
    referral_source text,
    plan_tier text,
    seats integer,
    is_trial boolean,
    churn_flag boolean
);


ALTER TABLE public.raw_accounts OWNER TO postgres;

--
-- Name: raw_churn_events; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.raw_churn_events (
    churn_event_id text,
    account_id text,
    churn_date date,
    reason_code text,
    refund_amount_usd numeric,
    preceding_upgrade_flag boolean,
    preceding_downgrade_flag boolean,
    is_reactivation boolean,
    feedback_text text
);


ALTER TABLE public.raw_churn_events OWNER TO postgres;

--
-- Name: raw_feature_usage; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.raw_feature_usage (
    usage_id text,
    subscription_id text,
    usage_date date,
    feature_name text,
    usage_count integer,
    usage_duration_secs integer,
    error_count integer,
    is_beta_feature boolean
);


ALTER TABLE public.raw_feature_usage OWNER TO postgres;

--
-- Name: raw_subscriptions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.raw_subscriptions (
    subscription_id text,
    account_id text,
    start_date date,
    end_date date,
    plan_tier text,
    seats integer,
    mrr_amount numeric,
    arr_amount numeric,
    is_trial boolean,
    upgrade_flag boolean,
    downgrade_flag boolean,
    churn_flag boolean,
    billing_frequency text,
    auto_renew_flag boolean
);


ALTER TABLE public.raw_subscriptions OWNER TO postgres;

--
-- Name: raw_support_tickets; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.raw_support_tickets (
    ticket_id text,
    account_id text,
    submitted_at timestamp without time zone,
    closed_at timestamp without time zone,
    resolution_time_hours numeric,
    priority text,
    first_response_time_minutes integer,
    satisfaction_score integer,
    escalation_flag boolean
);


ALTER TABLE public.raw_support_tickets OWNER TO postgres;

--
-- Name: stg_accounts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.stg_accounts (
    account_id text,
    account_name text,
    industry text,
    country text,
    signup_date date,
    referral_source text,
    plan_tier text,
    seats integer,
    is_trial boolean,
    churn_flag boolean
);


ALTER TABLE public.stg_accounts OWNER TO postgres;

--
-- Name: stg_churn_events; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.stg_churn_events (
    churn_event_id text,
    account_id text,
    churn_date date,
    reason_code text,
    refund_amount_usd numeric,
    preceding_upgrade_flag boolean,
    preceding_downgrade_flag boolean,
    is_reactivation boolean,
    feedback_text text
);


ALTER TABLE public.stg_churn_events OWNER TO postgres;

--
-- Name: stg_feature_usage; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.stg_feature_usage (
    usage_event_id bigint,
    usage_id text,
    subscription_id text,
    usage_date date,
    feature_name text,
    usage_count integer,
    usage_duration_secs integer,
    error_count integer,
    is_beta_feature boolean
);


ALTER TABLE public.stg_feature_usage OWNER TO postgres;

--
-- Name: stg_subscriptions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.stg_subscriptions (
    subscription_id text,
    account_id text,
    start_date date,
    end_date date,
    plan_tier text,
    seats integer,
    mrr_amount numeric,
    arr_amount numeric,
    is_trial boolean,
    upgrade_flag boolean,
    downgrade_flag boolean,
    churn_flag boolean,
    billing_frequency text,
    auto_renew_flag boolean
);


ALTER TABLE public.stg_subscriptions OWNER TO postgres;

--
-- Name: stg_support_tickets; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.stg_support_tickets (
    ticket_id text,
    account_id text,
    submitted_at timestamp without time zone,
    closed_at timestamp without time zone,
    resolution_time_hours numeric,
    priority text,
    first_response_time_minutes integer,
    satisfaction_score integer,
    escalation_flag boolean
);


ALTER TABLE public.stg_support_tickets OWNER TO postgres;

--
-- PostgreSQL database dump complete
--

\unrestrict b9f6wb0ZagqrU0aiY4R67WbQ7R0SZKam60brTgWAmAolnKvZXyZBFhzJyKdxKVO

