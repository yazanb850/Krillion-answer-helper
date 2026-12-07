--
-- PostgreSQL database dump
--

\restrict 7sjpICb4qrzD3sNZYgmww4lk9IXvZJaSTzCQQrb7Pb4izVjRkNkOJc2hVKLcjor

-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6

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

ALTER TABLE IF EXISTS ONLY public.prompt_spreads DROP CONSTRAINT IF EXISTS prompt_spreads_prompt_id_fkey;
ALTER TABLE IF EXISTS ONLY public.answers DROP CONSTRAINT IF EXISTS answers_prompt_id_fkey;
ALTER TABLE IF EXISTS ONLY public.answer_observations DROP CONSTRAINT IF EXISTS answer_observations_prompt_id_fkey;
DROP INDEX IF EXISTS public.scrape_jobs_kind_status_idx;
DROP INDEX IF EXISTS public.prompts_text_norm_trgm_idx;
DROP INDEX IF EXISTS public.prompts_text_norm_idx;
DROP INDEX IF EXISTS public.prompts_level_idx;
DROP INDEX IF EXISTS public.index_batches_payload_hash_key;
DROP INDEX IF EXISTS public.index_batches_client_id_created_at_idx;
DROP INDEX IF EXISTS public.chat_logs_created_at_idx;
DROP INDEX IF EXISTS public.answers_text_norm_trgm_idx;
DROP INDEX IF EXISTS public.answers_text_norm_idx;
DROP INDEX IF EXISTS public.answers_prompt_id_value_idx;
DROP INDEX IF EXISTS public.answer_observations_prompt_id_answer_norm_idx;
DROP INDEX IF EXISTS public.answer_observations_kind_idx;
DROP INDEX IF EXISTS public.answer_observations_dedupe_key_key;
DROP INDEX IF EXISTS public.answer_observations_created_at_idx;
ALTER TABLE IF EXISTS ONLY public.scrape_jobs DROP CONSTRAINT IF EXISTS scrape_jobs_pkey;
ALTER TABLE IF EXISTS ONLY public.prompts DROP CONSTRAINT IF EXISTS prompts_pkey;
ALTER TABLE IF EXISTS ONLY public.prompt_spreads DROP CONSTRAINT IF EXISTS prompt_spreads_pkey;
ALTER TABLE IF EXISTS ONLY public.index_batches DROP CONSTRAINT IF EXISTS index_batches_pkey;
ALTER TABLE IF EXISTS ONLY public.chat_logs DROP CONSTRAINT IF EXISTS chat_logs_pkey;
ALTER TABLE IF EXISTS ONLY public.answers DROP CONSTRAINT IF EXISTS answers_pkey;
ALTER TABLE IF EXISTS ONLY public.answer_observations DROP CONSTRAINT IF EXISTS answer_observations_pkey;
ALTER TABLE IF EXISTS ONLY public._prisma_migrations DROP CONSTRAINT IF EXISTS _prisma_migrations_pkey;
ALTER TABLE IF EXISTS public.chat_logs ALTER COLUMN id DROP DEFAULT;
ALTER TABLE IF EXISTS public.answer_observations ALTER COLUMN id DROP DEFAULT;
DROP TABLE IF EXISTS public.scrape_jobs;
DROP TABLE IF EXISTS public.prompts;
DROP TABLE IF EXISTS public.prompt_spreads;
DROP TABLE IF EXISTS public.index_batches;
DROP SEQUENCE IF EXISTS public.chat_logs_id_seq;
DROP TABLE IF EXISTS public.chat_logs;
DROP TABLE IF EXISTS public.answers;
DROP SEQUENCE IF EXISTS public.answer_observations_id_seq;
DROP TABLE IF EXISTS public.answer_observations;
DROP TABLE IF EXISTS public._prisma_migrations;
DROP TYPE IF EXISTS public."ObservationKind";
DROP EXTENSION IF EXISTS pg_trgm;
--
-- Name: pg_trgm; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA public;


--
-- Name: EXTENSION pg_trgm; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pg_trgm IS 'text similarity measurement and index searching based on trigrams';


--
-- Name: ObservationKind; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public."ObservationKind" AS ENUM (
    'BANK',
    'ACCEPTED',
    'REJECTED',
    'MANUAL'
);


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: _prisma_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public._prisma_migrations (
    id character varying(36) NOT NULL,
    checksum character varying(64) NOT NULL,
    finished_at timestamp with time zone,
    migration_name character varying(255) NOT NULL,
    logs text,
    rolled_back_at timestamp with time zone,
    started_at timestamp with time zone DEFAULT now() NOT NULL,
    applied_steps_count integer DEFAULT 0 NOT NULL
);


--
-- Name: answer_observations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.answer_observations (
    id bigint NOT NULL,
    dedupe_key text NOT NULL,
    prompt_id text NOT NULL,
    answer_text text NOT NULL,
    answer_norm text NOT NULL,
    kind public."ObservationKind" NOT NULL,
    tier integer,
    points integer,
    source text DEFAULT 'scraper'::text NOT NULL,
    created_at timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: answer_observations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.answer_observations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: answer_observations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.answer_observations_id_seq OWNED BY public.answer_observations.id;


--
-- Name: answers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.answers (
    prompt_id text NOT NULL,
    text text NOT NULL,
    text_norm text NOT NULL,
    value integer DEFAULT 0 NOT NULL,
    tier integer,
    confirmations integer DEFAULT 0 NOT NULL,
    contradictions integer DEFAULT 0 NOT NULL,
    verified boolean DEFAULT false NOT NULL,
    created_at timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(3) without time zone NOT NULL
);


--
-- Name: chat_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.chat_logs (
    id bigint NOT NULL,
    room_id text,
    author text NOT NULL,
    text text NOT NULL,
    lang text DEFAULT 'english'::text NOT NULL,
    is_command boolean DEFAULT false NOT NULL,
    source text DEFAULT 'userscript'::text NOT NULL,
    reply text,
    created_at timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: chat_logs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.chat_logs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: chat_logs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.chat_logs_id_seq OWNED BY public.chat_logs.id;


--
-- Name: index_batches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.index_batches (
    id text NOT NULL,
    client_id text NOT NULL,
    source text NOT NULL,
    payload_hash text NOT NULL,
    prompt_count integer NOT NULL,
    answer_count integer NOT NULL,
    created_at timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: prompt_spreads; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.prompt_spreads (
    prompt_id text NOT NULL,
    version integer DEFAULT 2 NOT NULL,
    counts jsonb NOT NULL,
    fetched_at timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: prompts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.prompts (
    id text NOT NULL,
    text text NOT NULL,
    text_norm text NOT NULL,
    cat text DEFAULT ''::text NOT NULL,
    level integer,
    deal_seen integer DEFAULT 0 NOT NULL,
    first_seen_at timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    last_seen_at timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_at timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp(3) without time zone NOT NULL
);


--
-- Name: scrape_jobs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.scrape_jobs (
    id text NOT NULL,
    kind text NOT NULL,
    status text DEFAULT 'running'::text NOT NULL,
    cursor jsonb,
    stats jsonb,
    error text,
    started_at timestamp(3) without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    finished_at timestamp(3) without time zone
);


--
-- Name: answer_observations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.answer_observations ALTER COLUMN id SET DEFAULT nextval('public.answer_observations_id_seq'::regclass);


--
-- Name: chat_logs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.chat_logs ALTER COLUMN id SET DEFAULT nextval('public.chat_logs_id_seq'::regclass);


--
-- Data for Name: _prisma_migrations; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public._prisma_migrations (id, checksum, finished_at, migration_name, logs, rolled_back_at, started_at, applied_steps_count) FROM stdin;
c9e51cd5-a481-403a-b70e-39379bce22cb	145df9210252d6fedf562b6a746e64e9bdadee41ed418b28bcc5d70322e31fe6	2026-12-02 19:49:47.037793+00	20261202194946_init	\N	\N	2026-12-02 19:49:46.789488+00	1
331c25e2-1636-42e8-aa30-07c3386ca3e0	121330f3cd1837c2c68b3e84edec537a28eae47ed84c283fcd5b07d32bbbf4e1	2026-12-02 19:54:44.146852+00	20261202195500_trgm_indexes	\N	\N	2026-12-02 19:54:44.096725+00	1
\.


--
-- Data for Name: answer_observations; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.answer_observations (id, dedupe_key, prompt_id, answer_text, answer_norm, kind, tier, points, source, created_at) FROM stdin;
1	bank:aqzz9h8dwcwd:0:apple	aqzz9h8dwcwd	Apple	apple	BANK	0	10	scraper	2026-12-02 20:23:13.415
2	bank:aqzz9h8dwcwd:0:dell	aqzz9h8dwcwd	Dell	dell	BANK	0	10	scraper	2026-12-02 20:23:13.415
3	bank:aqzz9h8dwcwd:0:hp	aqzz9h8dwcwd	HP	hp	BANK	0	10	scraper	2026-12-02 20:23:13.415
4	bank:aqzz9h8dwcwd:0:lenovo	aqzz9h8dwcwd	Lenovo	lenovo	BANK	0	10	scraper	2026-12-02 20:23:13.415
5	bank:aqzz9h8dwcwd:0:acer	aqzz9h8dwcwd	Acer	acer	BANK	0	10	scraper	2026-12-02 20:23:13.415
6	bank:aqzz9h8dwcwd:1:asus	aqzz9h8dwcwd	Asus	asus	BANK	1	15	scraper	2026-12-02 20:23:13.415
7	bank:aqzz9h8dwcwd:1:microsoft	aqzz9h8dwcwd	Microsoft	microsoft	BANK	1	15	scraper	2026-12-02 20:23:13.415
8	bank:aqzz9h8dwcwd:1:samsung	aqzz9h8dwcwd	Samsung	samsung	BANK	1	15	scraper	2026-12-02 20:23:13.415
9	bank:aqzz9h8dwcwd:1:toshiba	aqzz9h8dwcwd	Toshiba	toshiba	BANK	1	15	scraper	2026-12-02 20:23:13.415
10	bank:aqzz9h8dwcwd:1:sony	aqzz9h8dwcwd	Sony	sony	BANK	1	15	scraper	2026-12-02 20:23:13.415
11	bank:aqzz9h8dwcwd:1:alienware	aqzz9h8dwcwd	Alienware	alienware	BANK	1	15	scraper	2026-12-02 20:23:13.415
12	bank:aqzz9h8dwcwd:1:msi	aqzz9h8dwcwd	MSI	msi	BANK	1	15	scraper	2026-12-02 20:23:13.415
13	bank:aqzz9h8dwcwd:1:gateway	aqzz9h8dwcwd	Gateway	gateway	BANK	1	15	scraper	2026-12-02 20:23:13.415
14	bank:aqzz9h8dwcwd:1:ibm	aqzz9h8dwcwd	IBM	ibm	BANK	1	15	scraper	2026-12-02 20:23:13.415
15	bank:aqzz9h8dwcwd:1:compaq	aqzz9h8dwcwd	Compaq	compaq	BANK	1	15	scraper	2026-12-02 20:23:13.415
16	bank:aqzz9h8dwcwd:2:fujitsu	aqzz9h8dwcwd	Fujitsu	fujitsu	BANK	2	30	scraper	2026-12-02 20:23:13.415
17	bank:aqzz9h8dwcwd:2:aopen	aqzz9h8dwcwd	AOpen	aopen	BANK	2	30	scraper	2026-12-02 20:23:13.415
18	bank:aqzz9h8dwcwd:2:packard bell	aqzz9h8dwcwd	Packard Bell	packard bell	BANK	2	30	scraper	2026-12-02 20:23:13.415
19	bank:aqzz9h8dwcwd:2:razer	aqzz9h8dwcwd	Razer	razer	BANK	2	30	scraper	2026-12-02 20:23:13.415
20	bank:aqzz9h8dwcwd:2:lg	aqzz9h8dwcwd	LG	lg	BANK	2	30	scraper	2026-12-02 20:23:13.415
21	bank:aqzz9h8dwcwd:2:panasonic	aqzz9h8dwcwd	Panasonic	panasonic	BANK	2	30	scraper	2026-12-02 20:23:13.415
22	bank:aqzz9h8dwcwd:2:sharp	aqzz9h8dwcwd	Sharp	sharp	BANK	2	30	scraper	2026-12-02 20:23:13.415
23	bank:aqzz9h8dwcwd:2:nec	aqzz9h8dwcwd	NEC	nec	BANK	2	30	scraper	2026-12-02 20:23:13.415
24	bank:aqzz9h8dwcwd:2:casio	aqzz9h8dwcwd	Casio	casio	BANK	2	30	scraper	2026-12-02 20:23:13.415
25	bank:aqzz9h8dwcwd:2:epson	aqzz9h8dwcwd	Epson	epson	BANK	2	30	scraper	2026-12-02 20:23:13.415
26	bank:aqzz9h8dwcwd:3:acer aspire	aqzz9h8dwcwd	Acer Aspire	acer aspire	BANK	3	60	scraper	2026-12-02 20:23:13.415
27	bank:aqzz9h8dwcwd:3:acer predator	aqzz9h8dwcwd	Acer Predator	acer predator	BANK	3	60	scraper	2026-12-02 20:23:13.415
28	bank:aqzz9h8dwcwd:3:asus rog	aqzz9h8dwcwd	Asus ROG	asus rog	BANK	3	60	scraper	2026-12-02 20:23:13.415
29	bank:aqzz9h8dwcwd:3:asus vivobook	aqzz9h8dwcwd	Asus VivoBook	asus vivobook	BANK	3	60	scraper	2026-12-02 20:23:13.415
30	bank:aqzz9h8dwcwd:3:asus zenbook	aqzz9h8dwcwd	Asus ZenBook	asus zenbook	BANK	3	60	scraper	2026-12-02 20:23:13.415
31	bank:aqzz9h8dwcwd:3:dell inspiron	aqzz9h8dwcwd	Dell Inspiron	dell inspiron	BANK	3	60	scraper	2026-12-02 20:23:13.415
32	bank:aqzz9h8dwcwd:3:dell xps	aqzz9h8dwcwd	Dell XPS	dell xps	BANK	3	60	scraper	2026-12-02 20:23:13.415
33	bank:aqzz9h8dwcwd:3:dell alienware	aqzz9h8dwcwd	Dell Alienware	dell alienware	BANK	3	60	scraper	2026-12-02 20:23:13.415
34	bank:aqzz9h8dwcwd:3:hp pavilion	aqzz9h8dwcwd	HP Pavilion	hp pavilion	BANK	3	60	scraper	2026-12-02 20:23:13.415
35	bank:aqzz9h8dwcwd:3:hp envy	aqzz9h8dwcwd	HP Envy	hp envy	BANK	3	60	scraper	2026-12-02 20:23:13.415
36	bank:aqzz9h8dwcwd:4:trs 80	aqzz9h8dwcwd	TRS-80	trs 80	BANK	4	85	scraper	2026-12-02 20:23:13.415
37	bank:aqzz9h8dwcwd:4:amiga	aqzz9h8dwcwd	Amiga	amiga	BANK	4	85	scraper	2026-12-02 20:23:13.415
38	bank:aqzz9h8dwcwd:4:zx spectrum	aqzz9h8dwcwd	ZX Spectrum	zx spectrum	BANK	4	85	scraper	2026-12-02 20:23:13.415
39	bank:aqzz9h8dwcwd:4:osborne	aqzz9h8dwcwd	Osborne	osborne	BANK	4	85	scraper	2026-12-02 20:23:13.415
40	bank:aqzz9h8dwcwd:4:kaypro	aqzz9h8dwcwd	Kaypro	kaypro	BANK	4	85	scraper	2026-12-02 20:23:13.415
41	bank:aqzz9h8dwcwd:4:zenith	aqzz9h8dwcwd	Zenith	zenith	BANK	4	85	scraper	2026-12-02 20:23:13.415
42	bank:aqzz9h8dwcwd:4:victor	aqzz9h8dwcwd	Victor	victor	BANK	4	85	scraper	2026-12-02 20:23:13.415
43	bank:aqzz9h8dwcwd:4:bendix	aqzz9h8dwcwd	Bendix	bendix	BANK	4	85	scraper	2026-12-02 20:23:13.415
44	bank:aqzz9h8dwcwd:4:apricot	aqzz9h8dwcwd	Apricot	apricot	BANK	4	85	scraper	2026-12-02 20:23:13.415
45	bank:aqzz9h8dwcwd:4:amstrad	aqzz9h8dwcwd	Amstrad	amstrad	BANK	4	85	scraper	2026-12-02 20:23:13.415
46	bank:aqzz9h8dwcwd:5:mits	aqzz9h8dwcwd	MITS	mits	BANK	5	100	scraper	2026-12-02 20:23:13.415
47	bank:aqzz9h8dwcwd:5:imsai	aqzz9h8dwcwd	IMSAI	imsai	BANK	5	100	scraper	2026-12-02 20:23:13.415
48	bank:aqzz9h8dwcwd:5:vector graphic	aqzz9h8dwcwd	Vector Graphic	vector graphic	BANK	5	100	scraper	2026-12-02 20:23:13.415
49	bank:aqzz9h8dwcwd:5:teleram	aqzz9h8dwcwd	Teleram	teleram	BANK	5	100	scraper	2026-12-02 20:23:13.415
50	bank:aqzz9h8dwcwd:5:northgate	aqzz9h8dwcwd	Northgate	northgate	BANK	5	100	scraper	2026-12-02 20:23:13.415
51	bank:aqzz9h8dwcwd:5:microbee	aqzz9h8dwcwd	MicroBee	microbee	BANK	5	100	scraper	2026-12-02 20:23:13.415
52	bank:aqzz9h8dwcwd:5:tatung	aqzz9h8dwcwd	Tatung	tatung	BANK	5	100	scraper	2026-12-02 20:23:13.415
53	bank:aqzz9h8dwcwd:5:sord	aqzz9h8dwcwd	Sord	sord	BANK	5	100	scraper	2026-12-02 20:23:13.415
54	bank:aqzz9h8dwcwd:5:fm towns	aqzz9h8dwcwd	FM Towns	fm towns	BANK	5	100	scraper	2026-12-02 20:23:13.415
55	bank:aqzz9h8dwcwd:5:amax	aqzz9h8dwcwd	Amax	amax	BANK	5	100	scraper	2026-12-02 20:23:13.415
56	bank:1fl8wor1mwk1:0:english	1fl8wor1mwk1	English	english	BANK	0	10	scraper	2026-12-02 20:23:14.154
57	bank:1fl8wor1mwk1:0:spanish	1fl8wor1mwk1	Spanish	spanish	BANK	0	10	scraper	2026-12-02 20:23:14.154
58	bank:1fl8wor1mwk1:0:french	1fl8wor1mwk1	French	french	BANK	0	10	scraper	2026-12-02 20:23:14.154
59	bank:1fl8wor1mwk1:0:german	1fl8wor1mwk1	German	german	BANK	0	10	scraper	2026-12-02 20:23:14.154
60	bank:1fl8wor1mwk1:0:chinese	1fl8wor1mwk1	Chinese	chinese	BANK	0	10	scraper	2026-12-02 20:23:14.154
61	bank:1fl8wor1mwk1:0:japanese	1fl8wor1mwk1	Japanese	japanese	BANK	0	10	scraper	2026-12-02 20:23:14.154
62	bank:1fl8wor1mwk1:0:italian	1fl8wor1mwk1	Italian	italian	BANK	0	10	scraper	2026-12-02 20:23:14.154
63	bank:1fl8wor1mwk1:0:russian	1fl8wor1mwk1	Russian	russian	BANK	0	10	scraper	2026-12-02 20:23:14.154
64	bank:1fl8wor1mwk1:0:portuguese	1fl8wor1mwk1	Portuguese	portuguese	BANK	0	10	scraper	2026-12-02 20:23:14.154
65	bank:1fl8wor1mwk1:0:arabic	1fl8wor1mwk1	Arabic	arabic	BANK	0	10	scraper	2026-12-02 20:23:14.154
66	bank:1fl8wor1mwk1:1:mandarin	1fl8wor1mwk1	Mandarin	mandarin	BANK	1	15	scraper	2026-12-02 20:23:14.154
67	bank:1fl8wor1mwk1:1:korean	1fl8wor1mwk1	Korean	korean	BANK	1	15	scraper	2026-12-02 20:23:14.154
68	bank:1fl8wor1mwk1:1:latin	1fl8wor1mwk1	Latin	latin	BANK	1	15	scraper	2026-12-02 20:23:14.154
69	bank:1fl8wor1mwk1:2:dutch	1fl8wor1mwk1	Dutch	dutch	BANK	2	30	scraper	2026-12-02 20:23:14.154
70	bank:1fl8wor1mwk1:2:swedish	1fl8wor1mwk1	Swedish	swedish	BANK	2	30	scraper	2026-12-02 20:23:14.154
71	bank:1fl8wor1mwk1:2:norwegian	1fl8wor1mwk1	Norwegian	norwegian	BANK	2	30	scraper	2026-12-02 20:23:14.154
72	bank:1fl8wor1mwk1:2:danish	1fl8wor1mwk1	Danish	danish	BANK	2	30	scraper	2026-12-02 20:23:14.154
73	bank:1fl8wor1mwk1:2:finnish	1fl8wor1mwk1	Finnish	finnish	BANK	2	30	scraper	2026-12-02 20:23:14.154
74	bank:1fl8wor1mwk1:2:polish	1fl8wor1mwk1	Polish	polish	BANK	2	30	scraper	2026-12-02 20:23:14.154
75	bank:1fl8wor1mwk1:2:greek	1fl8wor1mwk1	Greek	greek	BANK	2	30	scraper	2026-12-02 20:23:14.154
76	bank:1fl8wor1mwk1:2:turkish	1fl8wor1mwk1	Turkish	turkish	BANK	2	30	scraper	2026-12-02 20:23:14.154
77	bank:1fl8wor1mwk1:2:hebrew	1fl8wor1mwk1	Hebrew	hebrew	BANK	2	30	scraper	2026-12-02 20:23:14.154
78	bank:1fl8wor1mwk1:2:vietnamese	1fl8wor1mwk1	Vietnamese	vietnamese	BANK	2	30	scraper	2026-12-02 20:23:14.154
79	bank:1fl8wor1mwk1:3:slovak	1fl8wor1mwk1	Slovak	slovak	BANK	3	60	scraper	2026-12-02 20:23:14.154
80	bank:1fl8wor1mwk1:3:slovenian	1fl8wor1mwk1	Slovenian	slovenian	BANK	3	60	scraper	2026-12-02 20:23:14.154
81	bank:1fl8wor1mwk1:3:lithuanian	1fl8wor1mwk1	Lithuanian	lithuanian	BANK	3	60	scraper	2026-12-02 20:23:14.154
82	bank:1fl8wor1mwk1:3:latvian	1fl8wor1mwk1	Latvian	latvian	BANK	3	60	scraper	2026-12-02 20:23:14.154
83	bank:1fl8wor1mwk1:3:estonian	1fl8wor1mwk1	Estonian	estonian	BANK	3	60	scraper	2026-12-02 20:23:14.154
84	bank:1fl8wor1mwk1:3:albanian	1fl8wor1mwk1	Albanian	albanian	BANK	3	60	scraper	2026-12-02 20:23:14.154
85	bank:1fl8wor1mwk1:3:macedonian	1fl8wor1mwk1	Macedonian	macedonian	BANK	3	60	scraper	2026-12-02 20:23:14.154
86	bank:1fl8wor1mwk1:3:bosnian	1fl8wor1mwk1	Bosnian	bosnian	BANK	3	60	scraper	2026-12-02 20:23:14.154
87	bank:1fl8wor1mwk1:3:georgian	1fl8wor1mwk1	Georgian	georgian	BANK	3	60	scraper	2026-12-02 20:23:14.154
88	bank:1fl8wor1mwk1:3:armenian	1fl8wor1mwk1	Armenian	armenian	BANK	3	60	scraper	2026-12-02 20:23:14.154
89	bank:1fl8wor1mwk1:4:manx	1fl8wor1mwk1	Manx	manx	BANK	4	85	scraper	2026-12-02 20:23:14.154
90	bank:1fl8wor1mwk1:4:coptic	1fl8wor1mwk1	Coptic	coptic	BANK	4	85	scraper	2026-12-02 20:23:14.154
91	bank:1fl8wor1mwk1:4:akkadian	1fl8wor1mwk1	Akkadian	akkadian	BANK	4	85	scraper	2026-12-02 20:23:14.154
92	bank:1fl8wor1mwk1:4:sumerian	1fl8wor1mwk1	Sumerian	sumerian	BANK	4	85	scraper	2026-12-02 20:23:14.154
93	bank:1fl8wor1mwk1:4:old norse	1fl8wor1mwk1	Old Norse	old norse	BANK	4	85	scraper	2026-12-02 20:23:14.154
94	bank:1fl8wor1mwk1:4:old english	1fl8wor1mwk1	Old English	old english	BANK	4	85	scraper	2026-12-02 20:23:14.154
95	bank:1fl8wor1mwk1:4:church slavonic	1fl8wor1mwk1	Church Slavonic	church slavonic	BANK	4	85	scraper	2026-12-02 20:23:14.154
96	bank:1fl8wor1mwk1:4:avestan	1fl8wor1mwk1	Avestan	avestan	BANK	4	85	scraper	2026-12-02 20:23:14.154
97	bank:1fl8wor1mwk1:4:pali	1fl8wor1mwk1	Pali	pali	BANK	4	85	scraper	2026-12-02 20:23:14.154
98	bank:1fl8wor1mwk1:4:geez	1fl8wor1mwk1	Ge'ez	geez	BANK	4	85	scraper	2026-12-02 20:23:14.154
99	bank:1fl8wor1mwk1:5:toki pona	1fl8wor1mwk1	Toki Pona	toki pona	BANK	5	100	scraper	2026-12-02 20:23:14.154
100	bank:1fl8wor1mwk1:5:solresol	1fl8wor1mwk1	Solresol	solresol	BANK	5	100	scraper	2026-12-02 20:23:14.154
101	bank:1fl8wor1mwk1:5:silbo gomero	1fl8wor1mwk1	Silbo Gomero	silbo gomero	BANK	5	100	scraper	2026-12-02 20:23:14.154
102	bank:1fl8wor1mwk1:5:piraha	1fl8wor1mwk1	Piraha	piraha	BANK	5	100	scraper	2026-12-02 20:23:14.154
103	bank:1fl8wor1mwk1:5:ket	1fl8wor1mwk1	Ket	ket	BANK	5	100	scraper	2026-12-02 20:23:14.154
104	bank:1fl8wor1mwk1:5:nivkh	1fl8wor1mwk1	Nivkh	nivkh	BANK	5	100	scraper	2026-12-02 20:23:14.154
105	bank:1fl8wor1mwk1:5:tocharian	1fl8wor1mwk1	Tocharian	tocharian	BANK	5	100	scraper	2026-12-02 20:23:14.154
106	bank:1fl8wor1mwk1:5:hurrian	1fl8wor1mwk1	Hurrian	hurrian	BANK	5	100	scraper	2026-12-02 20:23:14.154
107	bank:1fl8wor1mwk1:5:elamite	1fl8wor1mwk1	Elamite	elamite	BANK	5	100	scraper	2026-12-02 20:23:14.154
108	bank:1fl8wor1mwk1:5:tangut	1fl8wor1mwk1	Tangut	tangut	BANK	5	100	scraper	2026-12-02 20:23:14.154
109	bank:1nqygnw1w09z:0:gold	1nqygnw1w09z	Gold	gold	BANK	0	10	scraper	2026-12-02 20:23:15.144
110	bank:1nqygnw1w09z:0:silver	1nqygnw1w09z	Silver	silver	BANK	0	10	scraper	2026-12-02 20:23:15.144
111	bank:1nqygnw1w09z:0:iron	1nqygnw1w09z	Iron	iron	BANK	0	10	scraper	2026-12-02 20:23:15.144
112	bank:1nqygnw1w09z:0:copper	1nqygnw1w09z	Copper	copper	BANK	0	10	scraper	2026-12-02 20:23:15.144
113	bank:1nqygnw1w09z:0:steel	1nqygnw1w09z	Steel	steel	BANK	0	10	scraper	2026-12-02 20:23:15.144
114	bank:1nqygnw1w09z:0:aluminium	1nqygnw1w09z	Aluminium	aluminium	BANK	0	10	scraper	2026-12-02 20:23:15.144
115	bank:1nqygnw1w09z:0:bronze	1nqygnw1w09z	Bronze	bronze	BANK	0	10	scraper	2026-12-02 20:23:15.144
116	bank:1nqygnw1w09z:0:platinum	1nqygnw1w09z	Platinum	platinum	BANK	0	10	scraper	2026-12-02 20:23:15.144
117	bank:1nqygnw1w09z:0:lead	1nqygnw1w09z	Lead	lead	BANK	0	10	scraper	2026-12-02 20:23:15.144
118	bank:1nqygnw1w09z:0:tin	1nqygnw1w09z	Tin	tin	BANK	0	10	scraper	2026-12-02 20:23:15.144
119	bank:1nqygnw1w09z:1:brass	1nqygnw1w09z	Brass	brass	BANK	1	15	scraper	2026-12-02 20:23:15.144
120	bank:1nqygnw1w09z:1:nickel	1nqygnw1w09z	Nickel	nickel	BANK	1	15	scraper	2026-12-02 20:23:15.144
121	bank:1nqygnw1w09z:2:zinc	1nqygnw1w09z	Zinc	zinc	BANK	2	30	scraper	2026-12-02 20:23:15.144
122	bank:1nqygnw1w09z:2:mercury	1nqygnw1w09z	Mercury	mercury	BANK	2	30	scraper	2026-12-02 20:23:15.144
123	bank:1nqygnw1w09z:2:titanium	1nqygnw1w09z	Titanium	titanium	BANK	2	30	scraper	2026-12-02 20:23:15.144
124	bank:1nqygnw1w09z:2:tungsten	1nqygnw1w09z	Tungsten	tungsten	BANK	2	30	scraper	2026-12-02 20:23:15.144
125	bank:1nqygnw1w09z:2:chromium	1nqygnw1w09z	Chromium	chromium	BANK	2	30	scraper	2026-12-02 20:23:15.144
126	bank:1nqygnw1w09z:2:magnesium	1nqygnw1w09z	Magnesium	magnesium	BANK	2	30	scraper	2026-12-02 20:23:15.144
127	bank:1nqygnw1w09z:2:uranium	1nqygnw1w09z	Uranium	uranium	BANK	2	30	scraper	2026-12-02 20:23:15.144
128	bank:1nqygnw1w09z:2:cobalt	1nqygnw1w09z	Cobalt	cobalt	BANK	2	30	scraper	2026-12-02 20:23:15.144
129	bank:1nqygnw1w09z:2:manganese	1nqygnw1w09z	Manganese	manganese	BANK	2	30	scraper	2026-12-02 20:23:15.144
130	bank:1nqygnw1w09z:2:sodium	1nqygnw1w09z	Sodium	sodium	BANK	2	30	scraper	2026-12-02 20:23:15.144
131	bank:1nqygnw1w09z:3:tantalum	1nqygnw1w09z	Tantalum	tantalum	BANK	3	60	scraper	2026-12-02 20:23:15.144
132	bank:1nqygnw1w09z:3:niobium	1nqygnw1w09z	Niobium	niobium	BANK	3	60	scraper	2026-12-02 20:23:15.144
133	bank:1nqygnw1w09z:3:indium	1nqygnw1w09z	Indium	indium	BANK	3	60	scraper	2026-12-02 20:23:15.144
134	bank:1nqygnw1w09z:3:thallium	1nqygnw1w09z	Thallium	thallium	BANK	3	60	scraper	2026-12-02 20:23:15.144
135	bank:1nqygnw1w09z:3:scandium	1nqygnw1w09z	Scandium	scandium	BANK	3	60	scraper	2026-12-02 20:23:15.144
136	bank:1nqygnw1w09z:3:yttrium	1nqygnw1w09z	Yttrium	yttrium	BANK	3	60	scraper	2026-12-02 20:23:15.144
137	bank:1nqygnw1w09z:3:rubidium	1nqygnw1w09z	Rubidium	rubidium	BANK	3	60	scraper	2026-12-02 20:23:15.144
138	bank:1nqygnw1w09z:3:barium	1nqygnw1w09z	Barium	barium	BANK	3	60	scraper	2026-12-02 20:23:15.144
139	bank:1nqygnw1w09z:3:lanthanum	1nqygnw1w09z	Lanthanum	lanthanum	BANK	3	60	scraper	2026-12-02 20:23:15.144
140	bank:1nqygnw1w09z:3:cerium	1nqygnw1w09z	Cerium	cerium	BANK	3	60	scraper	2026-12-02 20:23:15.144
141	bank:1nqygnw1w09z:4:ruthenium	1nqygnw1w09z	Ruthenium	ruthenium	BANK	4	85	scraper	2026-12-02 20:23:15.144
142	bank:1nqygnw1w09z:4:rhenium	1nqygnw1w09z	Rhenium	rhenium	BANK	4	85	scraper	2026-12-02 20:23:15.144
143	bank:1nqygnw1w09z:4:hafnium	1nqygnw1w09z	Hafnium	hafnium	BANK	4	85	scraper	2026-12-02 20:23:15.144
144	bank:1nqygnw1w09z:4:polonium	1nqygnw1w09z	Polonium	polonium	BANK	4	85	scraper	2026-12-02 20:23:15.144
145	bank:1nqygnw1w09z:4:electrum	1nqygnw1w09z	Electrum	electrum	BANK	4	85	scraper	2026-12-02 20:23:15.144
146	bank:1nqygnw1w09z:4:duralumin	1nqygnw1w09z	Duralumin	duralumin	BANK	4	85	scraper	2026-12-02 20:23:15.144
147	bank:1nqygnw1w09z:4:nichrome	1nqygnw1w09z	Nichrome	nichrome	BANK	4	85	scraper	2026-12-02 20:23:15.144
148	bank:1nqygnw1w09z:4:samarium	1nqygnw1w09z	Samarium	samarium	BANK	4	85	scraper	2026-12-02 20:23:15.144
149	bank:1nqygnw1w09z:4:europium	1nqygnw1w09z	Europium	europium	BANK	4	85	scraper	2026-12-02 20:23:15.144
150	bank:1nqygnw1w09z:4:gadolinium	1nqygnw1w09z	Gadolinium	gadolinium	BANK	4	85	scraper	2026-12-02 20:23:15.144
151	bank:1nqygnw1w09z:5:holmium	1nqygnw1w09z	Holmium	holmium	BANK	5	100	scraper	2026-12-02 20:23:15.144
152	bank:1nqygnw1w09z:5:thulium	1nqygnw1w09z	Thulium	thulium	BANK	5	100	scraper	2026-12-02 20:23:15.144
153	bank:1nqygnw1w09z:5:lutetium	1nqygnw1w09z	Lutetium	lutetium	BANK	5	100	scraper	2026-12-02 20:23:15.144
154	bank:1nqygnw1w09z:5:protactinium	1nqygnw1w09z	Protactinium	protactinium	BANK	5	100	scraper	2026-12-02 20:23:15.144
155	bank:1nqygnw1w09z:5:mu metal	1nqygnw1w09z	Mu-Metal	mu metal	BANK	5	100	scraper	2026-12-02 20:23:15.144
156	bank:1292cj18s78b:0:bird	1292cj18s78b	Bird	bird	BANK	0	10	scraper	2026-12-02 20:23:16.063
157	bank:1292cj18s78b:0:plane	1292cj18s78b	Plane	plane	BANK	0	10	scraper	2026-12-02 20:23:16.063
158	bank:1292cj18s78b:0:bat	1292cj18s78b	Bat	bat	BANK	0	10	scraper	2026-12-02 20:23:16.063
159	bank:1292cj18s78b:0:butterfly	1292cj18s78b	Butterfly	butterfly	BANK	0	10	scraper	2026-12-02 20:23:16.063
160	bank:1292cj18s78b:0:bee	1292cj18s78b	Bee	bee	BANK	0	10	scraper	2026-12-02 20:23:16.063
161	bank:1292cj18s78b:1:helicopter	1292cj18s78b	Helicopter	helicopter	BANK	1	15	scraper	2026-12-02 20:23:16.063
162	bank:1292cj18s78b:1:eagle	1292cj18s78b	Eagle	eagle	BANK	1	15	scraper	2026-12-02 20:23:16.063
163	bank:1292cj18s78b:1:fly	1292cj18s78b	Fly	fly	BANK	1	15	scraper	2026-12-02 20:23:16.063
164	bank:1292cj18s78b:1:mosquito	1292cj18s78b	Mosquito	mosquito	BANK	1	15	scraper	2026-12-02 20:23:16.063
165	bank:1292cj18s78b:1:dragonfly	1292cj18s78b	Dragonfly	dragonfly	BANK	1	15	scraper	2026-12-02 20:23:16.063
166	bank:1292cj18s78b:1:owl	1292cj18s78b	Owl	owl	BANK	1	15	scraper	2026-12-02 20:23:16.063
167	bank:1292cj18s78b:1:rocket	1292cj18s78b	Rocket	rocket	BANK	1	15	scraper	2026-12-02 20:23:16.063
168	bank:1292cj18s78b:1:kite	1292cj18s78b	Kite	kite	BANK	1	15	scraper	2026-12-02 20:23:16.063
169	bank:1292cj18s78b:1:superman	1292cj18s78b	Superman	superman	BANK	1	15	scraper	2026-12-02 20:23:16.063
170	bank:1292cj18s78b:1:hot air balloon	1292cj18s78b	Hot Air Balloon	hot air balloon	BANK	1	15	scraper	2026-12-02 20:23:16.063
171	bank:1292cj18s78b:2:hawk	1292cj18s78b	Hawk	hawk	BANK	2	30	scraper	2026-12-02 20:23:16.063
172	bank:1292cj18s78b:2:falcon	1292cj18s78b	Falcon	falcon	BANK	2	30	scraper	2026-12-02 20:23:16.063
173	bank:1292cj18s78b:2:pigeon	1292cj18s78b	Pigeon	pigeon	BANK	2	30	scraper	2026-12-02 20:23:16.063
174	bank:1292cj18s78b:2:dove	1292cj18s78b	Dove	dove	BANK	2	30	scraper	2026-12-02 20:23:16.063
175	bank:1292cj18s78b:2:sparrow	1292cj18s78b	Sparrow	sparrow	BANK	2	30	scraper	2026-12-02 20:23:16.063
176	bank:1292cj18s78b:2:seagull	1292cj18s78b	Seagull	seagull	BANK	2	30	scraper	2026-12-02 20:23:16.063
177	bank:1292cj18s78b:2:crow	1292cj18s78b	Crow	crow	BANK	2	30	scraper	2026-12-02 20:23:16.063
178	bank:1292cj18s78b:2:parrot	1292cj18s78b	Parrot	parrot	BANK	2	30	scraper	2026-12-02 20:23:16.063
179	bank:1292cj18s78b:2:swan	1292cj18s78b	Swan	swan	BANK	2	30	scraper	2026-12-02 20:23:16.063
180	bank:1292cj18s78b:2:goose	1292cj18s78b	Goose	goose	BANK	2	30	scraper	2026-12-02 20:23:16.063
181	bank:1292cj18s78b:3:albatross	1292cj18s78b	Albatross	albatross	BANK	3	60	scraper	2026-12-02 20:23:16.063
182	bank:1292cj18s78b:3:kestrel	1292cj18s78b	Kestrel	kestrel	BANK	3	60	scraper	2026-12-02 20:23:16.063
183	bank:1292cj18s78b:3:osprey	1292cj18s78b	Osprey	osprey	BANK	3	60	scraper	2026-12-02 20:23:16.063
184	bank:1292cj18s78b:3:heron	1292cj18s78b	Heron	heron	BANK	3	60	scraper	2026-12-02 20:23:16.063
185	bank:1292cj18s78b:3:stork	1292cj18s78b	Stork	stork	BANK	3	60	scraper	2026-12-02 20:23:16.063
186	bank:1292cj18s78b:3:crane	1292cj18s78b	Crane	crane	BANK	3	60	scraper	2026-12-02 20:23:16.063
187	bank:1292cj18s78b:3:swift	1292cj18s78b	Swift	swift	BANK	3	60	scraper	2026-12-02 20:23:16.063
188	bank:1292cj18s78b:3:swallow	1292cj18s78b	Swallow	swallow	BANK	3	60	scraper	2026-12-02 20:23:16.063
189	bank:1292cj18s78b:3:kingfisher	1292cj18s78b	Kingfisher	kingfisher	BANK	3	60	scraper	2026-12-02 20:23:16.063
190	bank:1292cj18s78b:3:woodpecker	1292cj18s78b	Woodpecker	woodpecker	BANK	3	60	scraper	2026-12-02 20:23:16.063
191	bank:1292cj18s78b:4:lammergeier	1292cj18s78b	Lammergeier	lammergeier	BANK	4	85	scraper	2026-12-02 20:23:16.063
192	bank:1292cj18s78b:4:potoo	1292cj18s78b	Potoo	potoo	BANK	4	85	scraper	2026-12-02 20:23:16.063
193	bank:1292cj18s78b:4:wallcreeper	1292cj18s78b	Wallcreeper	wallcreeper	BANK	4	85	scraper	2026-12-02 20:23:16.063
194	bank:1292cj18s78b:4:frigatebird	1292cj18s78b	Frigatebird	frigatebird	BANK	4	85	scraper	2026-12-02 20:23:16.063
195	bank:1292cj18s78b:4:bee hummingbird	1292cj18s78b	Bee Hummingbird	bee hummingbird	BANK	4	85	scraper	2026-12-02 20:23:16.063
196	bank:1292cj18s78b:4:arctic tern	1292cj18s78b	Arctic Tern	arctic tern	BANK	4	85	scraper	2026-12-02 20:23:16.063
197	bank:1292cj18s78b:4:bar headed goose	1292cj18s78b	Bar-Headed Goose	bar headed goose	BANK	4	85	scraper	2026-12-02 20:23:16.063
198	bank:1292cj18s78b:4:secretarybird	1292cj18s78b	Secretarybird	secretarybird	BANK	4	85	scraper	2026-12-02 20:23:16.063
199	bank:1292cj18s78b:4:oilbird	1292cj18s78b	Oilbird	oilbird	BANK	4	85	scraper	2026-12-02 20:23:16.063
200	bank:1292cj18s78b:4:quetzal	1292cj18s78b	Quetzal	quetzal	BANK	4	85	scraper	2026-12-02 20:23:16.063
201	bank:1292cj18s78b:5:sharovipteryx	1292cj18s78b	Sharovipteryx	sharovipteryx	BANK	5	100	scraper	2026-12-02 20:23:16.063
202	bank:1292cj18s78b:5:coelurosauravus	1292cj18s78b	Coelurosauravus	coelurosauravus	BANK	5	100	scraper	2026-12-02 20:23:16.063
203	bank:1292cj18s78b:5:yi qi	1292cj18s78b	Yi Qi	yi qi	BANK	5	100	scraper	2026-12-02 20:23:16.063
204	bank:1292cj18s78b:5:volaticotherium	1292cj18s78b	Volaticotherium	volaticotherium	BANK	5	100	scraper	2026-12-02 20:23:16.063
205	bank:1292cj18s78b:5:paradise tree snake	1292cj18s78b	Paradise Tree Snake	paradise tree snake	BANK	5	100	scraper	2026-12-02 20:23:16.063
206	bank:1292cj18s78b:5:alsomitra seed	1292cj18s78b	Alsomitra Seed	alsomitra seed	BANK	5	100	scraper	2026-12-02 20:23:16.063
207	bank:1292cj18s78b:5:gliding ant	1292cj18s78b	Gliding Ant	gliding ant	BANK	5	100	scraper	2026-12-02 20:23:16.063
208	bank:1292cj18s78b:5:twisted wing parasite	1292cj18s78b	Twisted-Wing Parasite	twisted wing parasite	BANK	5	100	scraper	2026-12-02 20:23:16.063
209	bank:1292cj18s78b:5:kytoon	1292cj18s78b	Kytoon	kytoon	BANK	5	100	scraper	2026-12-02 20:23:16.063
210	bank:1292cj18s78b:5:rockoon	1292cj18s78b	Rockoon	rockoon	BANK	5	100	scraper	2026-12-02 20:23:16.063
211	bank:2i86c64e92tj:0:gasoline	2i86c64e92tj	Gasoline	gasoline	BANK	0	10	scraper	2026-12-02 20:23:17.039
212	bank:2i86c64e92tj:0:paper	2i86c64e92tj	Paper	paper	BANK	0	10	scraper	2026-12-02 20:23:17.039
213	bank:2i86c64e92tj:0:wood	2i86c64e92tj	Wood	wood	BANK	0	10	scraper	2026-12-02 20:23:17.039
214	bank:2i86c64e92tj:0:alcohol	2i86c64e92tj	Alcohol	alcohol	BANK	0	10	scraper	2026-12-02 20:23:17.039
215	bank:2i86c64e92tj:0:oil	2i86c64e92tj	Oil	oil	BANK	0	10	scraper	2026-12-02 20:23:17.039
216	bank:2i86c64e92tj:0:propane	2i86c64e92tj	Propane	propane	BANK	0	10	scraper	2026-12-02 20:23:17.039
217	bank:2i86c64e92tj:0:matches	2i86c64e92tj	Matches	matches	BANK	0	10	scraper	2026-12-02 20:23:17.039
218	bank:2i86c64e92tj:0:lighter fluid	2i86c64e92tj	Lighter Fluid	lighter fluid	BANK	0	10	scraper	2026-12-02 20:23:17.039
219	bank:2i86c64e92tj:0:hairspray	2i86c64e92tj	Hairspray	hairspray	BANK	0	10	scraper	2026-12-02 20:23:17.039
220	bank:2i86c64e92tj:1:natural gas	2i86c64e92tj	Natural Gas	natural gas	BANK	1	15	scraper	2026-12-02 20:23:17.039
221	bank:2i86c64e92tj:1:kerosene	2i86c64e92tj	Kerosene	kerosene	BANK	1	15	scraper	2026-12-02 20:23:17.039
222	bank:2i86c64e92tj:1:butane	2i86c64e92tj	Butane	butane	BANK	1	15	scraper	2026-12-02 20:23:17.039
223	bank:2i86c64e92tj:1:diesel	2i86c64e92tj	Diesel	diesel	BANK	1	15	scraper	2026-12-02 20:23:17.039
224	bank:2i86c64e92tj:1:rubbing alcohol	2i86c64e92tj	Rubbing Alcohol	rubbing alcohol	BANK	1	15	scraper	2026-12-02 20:23:17.039
225	bank:2i86c64e92tj:1:hydrogen	2i86c64e92tj	Hydrogen	hydrogen	BANK	1	15	scraper	2026-12-02 20:23:17.039
226	bank:2i86c64e92tj:1:gunpowder	2i86c64e92tj	Gunpowder	gunpowder	BANK	1	15	scraper	2026-12-02 20:23:17.039
227	bank:2i86c64e92tj:1:fireworks	2i86c64e92tj	Fireworks	fireworks	BANK	1	15	scraper	2026-12-02 20:23:17.039
228	bank:2i86c64e92tj:1:candle	2i86c64e92tj	Candle	candle	BANK	1	15	scraper	2026-12-02 20:23:17.039
229	bank:2i86c64e92tj:1:cardboard	2i86c64e92tj	Cardboard	cardboard	BANK	1	15	scraper	2026-12-02 20:23:17.039
230	bank:2i86c64e92tj:2:methane	2i86c64e92tj	Methane	methane	BANK	2	30	scraper	2026-12-02 20:23:17.039
231	bank:2i86c64e92tj:2:ethanol	2i86c64e92tj	Ethanol	ethanol	BANK	2	30	scraper	2026-12-02 20:23:17.039
232	bank:2i86c64e92tj:2:jet fuel	2i86c64e92tj	Jet Fuel	jet fuel	BANK	2	30	scraper	2026-12-02 20:23:17.039
233	bank:2i86c64e92tj:2:napalm	2i86c64e92tj	Napalm	napalm	BANK	2	30	scraper	2026-12-02 20:23:17.039
234	bank:2i86c64e92tj:2:dynamite	2i86c64e92tj	Dynamite	dynamite	BANK	2	30	scraper	2026-12-02 20:23:17.039
235	bank:2i86c64e92tj:2:straw	2i86c64e92tj	Straw	straw	BANK	2	30	scraper	2026-12-02 20:23:17.039
236	bank:2i86c64e92tj:2:dry leaves	2i86c64e92tj	Dry Leaves	dry leaves	BANK	2	30	scraper	2026-12-02 20:23:17.039
237	bank:2i86c64e92tj:2:grass	2i86c64e92tj	Grass	grass	BANK	2	30	scraper	2026-12-02 20:23:17.039
238	bank:2i86c64e92tj:2:hair	2i86c64e92tj	Hair	hair	BANK	2	30	scraper	2026-12-02 20:23:17.039
239	bank:2i86c64e92tj:2:cotton	2i86c64e92tj	Cotton	cotton	BANK	2	30	scraper	2026-12-02 20:23:17.039
240	bank:2i86c64e92tj:3:tnt	2i86c64e92tj	TNT	tnt	BANK	3	60	scraper	2026-12-02 20:23:17.039
241	bank:2i86c64e92tj:3:methanol	2i86c64e92tj	Methanol	methanol	BANK	3	60	scraper	2026-12-02 20:23:17.039
242	bank:2i86c64e92tj:3:acetylene	2i86c64e92tj	Acetylene	acetylene	BANK	3	60	scraper	2026-12-02 20:23:17.039
243	bank:2i86c64e92tj:3:ether	2i86c64e92tj	Ether	ether	BANK	3	60	scraper	2026-12-02 20:23:17.039
244	bank:2i86c64e92tj:3:sawdust	2i86c64e92tj	Sawdust	sawdust	BANK	3	60	scraper	2026-12-02 20:23:17.039
245	bank:2i86c64e92tj:3:dryer lint	2i86c64e92tj	Dryer Lint	dryer lint	BANK	3	60	scraper	2026-12-02 20:23:17.039
246	bank:2i86c64e92tj:3:tinder	2i86c64e92tj	Tinder	tinder	BANK	3	60	scraper	2026-12-02 20:23:17.039
247	bank:2i86c64e92tj:3:kindling	2i86c64e92tj	Kindling	kindling	BANK	3	60	scraper	2026-12-02 20:23:17.039
248	bank:2i86c64e92tj:3:firelighters	2i86c64e92tj	Firelighters	firelighters	BANK	3	60	scraper	2026-12-02 20:23:17.039
249	bank:2i86c64e92tj:3:sparklers	2i86c64e92tj	Sparklers	sparklers	BANK	3	60	scraper	2026-12-02 20:23:17.039
250	bank:2i86c64e92tj:4:benzene	2i86c64e92tj	Benzene	benzene	BANK	4	85	scraper	2026-12-02 20:23:17.039
251	bank:2i86c64e92tj:4:toluene	2i86c64e92tj	Toluene	toluene	BANK	4	85	scraper	2026-12-02 20:23:17.039
252	bank:2i86c64e92tj:4:nitroglycerin	2i86c64e92tj	Nitroglycerin	nitroglycerin	BANK	4	85	scraper	2026-12-02 20:23:17.039
253	bank:2i86c64e92tj:4:greek fire	2i86c64e92tj	Greek Fire	greek fire	BANK	4	85	scraper	2026-12-02 20:23:17.039
254	bank:2i86c64e92tj:4:flash paper	2i86c64e92tj	Flash Paper	flash paper	BANK	4	85	scraper	2026-12-02 20:23:17.039
255	bank:2i86c64e92tj:4:thermite	2i86c64e92tj	Thermite	thermite	BANK	4	85	scraper	2026-12-02 20:23:17.039
256	bank:2i86c64e92tj:4:rubber cement	2i86c64e92tj	Rubber Cement	rubber cement	BANK	4	85	scraper	2026-12-02 20:23:17.039
257	bank:2i86c64e92tj:4:pine resin	2i86c64e92tj	Pine Resin	pine resin	BANK	4	85	scraper	2026-12-02 20:23:17.039
258	bank:2i86c64e92tj:5:hexane	2i86c64e92tj	Hexane	hexane	BANK	5	100	scraper	2026-12-02 20:23:17.039
259	bank:2i86c64e92tj:5:pentane	2i86c64e92tj	Pentane	pentane	BANK	5	100	scraper	2026-12-02 20:23:17.039
260	bank:2i86c64e92tj:5:xylene	2i86c64e92tj	Xylene	xylene	BANK	5	100	scraper	2026-12-02 20:23:17.039
261	bank:2i86c64e92tj:5:carbon disulfide	2i86c64e92tj	Carbon Disulfide	carbon disulfide	BANK	5	100	scraper	2026-12-02 20:23:17.039
262	bank:2i86c64e92tj:5:ethylene	2i86c64e92tj	Ethylene	ethylene	BANK	5	100	scraper	2026-12-02 20:23:17.039
263	bank:2i86c64e92tj:5:cordite	2i86c64e92tj	Cordite	cordite	BANK	5	100	scraper	2026-12-02 20:23:17.039
264	bank:2i86c64e92tj:5:guncotton	2i86c64e92tj	Guncotton	guncotton	BANK	5	100	scraper	2026-12-02 20:23:17.039
265	bank:2i86c64e92tj:5:celluloid	2i86c64e92tj	Celluloid	celluloid	BANK	5	100	scraper	2026-12-02 20:23:17.039
266	bank:2i86c64e92tj:5:nitrate film	2i86c64e92tj	Nitrate Film	nitrate film	BANK	5	100	scraper	2026-12-02 20:23:17.039
267	bank:2i86c64e92tj:5:fatwood	2i86c64e92tj	Fatwood	fatwood	BANK	5	100	scraper	2026-12-02 20:23:17.039
268	bank:1e5hn847qstr:0:starbucks	1e5hn847qstr	Starbucks	starbucks	BANK	0	10	scraper	2026-12-02 20:23:17.995
269	bank:1e5hn847qstr:0:folgers	1e5hn847qstr	Folgers	folgers	BANK	0	10	scraper	2026-12-02 20:23:17.995
270	bank:1e5hn847qstr:0:nescafe	1e5hn847qstr	Nescafe	nescafe	BANK	0	10	scraper	2026-12-02 20:23:17.995
271	bank:1e5hn847qstr:0:maxwell house	1e5hn847qstr	Maxwell House	maxwell house	BANK	0	10	scraper	2026-12-02 20:23:17.995
272	bank:1e5hn847qstr:0:dunkin	1e5hn847qstr	Dunkin	dunkin	BANK	0	10	scraper	2026-12-02 20:23:17.995
273	bank:1e5hn847qstr:1:lavazza	1e5hn847qstr	Lavazza	lavazza	BANK	1	15	scraper	2026-12-02 20:23:17.995
274	bank:1e5hn847qstr:1:illy	1e5hn847qstr	Illy	illy	BANK	1	15	scraper	2026-12-02 20:23:17.995
275	bank:1e5hn847qstr:1:peets coffee	1e5hn847qstr	Peets Coffee	peets coffee	BANK	1	15	scraper	2026-12-02 20:23:17.995
276	bank:1e5hn847qstr:1:costa coffee	1e5hn847qstr	Costa Coffee	costa coffee	BANK	1	15	scraper	2026-12-02 20:23:17.995
277	bank:1e5hn847qstr:1:tim hortons	1e5hn847qstr	Tim Hortons	tim hortons	BANK	1	15	scraper	2026-12-02 20:23:17.995
278	bank:1e5hn847qstr:1:jacobs	1e5hn847qstr	Jacobs	jacobs	BANK	1	15	scraper	2026-12-02 20:23:17.995
279	bank:1e5hn847qstr:1:kenco	1e5hn847qstr	Kenco	kenco	BANK	1	15	scraper	2026-12-02 20:23:17.995
280	bank:1e5hn847qstr:1:carte noire	1e5hn847qstr	Carte Noire	carte noire	BANK	1	15	scraper	2026-12-02 20:23:17.995
281	bank:1e5hn847qstr:1:cafe bustelo	1e5hn847qstr	Café Bustelo	cafe bustelo	BANK	1	15	scraper	2026-12-02 20:23:17.995
282	bank:1e5hn847qstr:1:gevalia	1e5hn847qstr	Gevalia	gevalia	BANK	1	15	scraper	2026-12-02 20:23:17.995
283	bank:1e5hn847qstr:2:tasters choice	1e5hn847qstr	Taster's Choice	tasters choice	BANK	2	30	scraper	2026-12-02 20:23:17.995
284	bank:1e5hn847qstr:2:eight oclock coffee	1e5hn847qstr	Eight O'Clock Coffee	eight oclock coffee	BANK	2	30	scraper	2026-12-02 20:23:17.995
285	bank:1e5hn847qstr:2:hills bros	1e5hn847qstr	Hills Bros	hills bros	BANK	2	30	scraper	2026-12-02 20:23:17.995
286	bank:1e5hn847qstr:2:community coffee	1e5hn847qstr	Community Coffee	community coffee	BANK	2	30	scraper	2026-12-02 20:23:17.995
287	bank:1e5hn847qstr:2:chock full onuts	1e5hn847qstr	Chock Full O'Nuts	chock full onuts	BANK	2	30	scraper	2026-12-02 20:23:17.995
288	bank:1e5hn847qstr:2:mccafe	1e5hn847qstr	McCafe	mccafe	BANK	2	30	scraper	2026-12-02 20:23:17.995
289	bank:1e5hn847qstr:2:death wish coffee	1e5hn847qstr	Death Wish Coffee	death wish coffee	BANK	2	30	scraper	2026-12-02 20:23:17.995
290	bank:1e5hn847qstr:2:green mountain coffee	1e5hn847qstr	Green Mountain Coffee	green mountain coffee	BANK	2	30	scraper	2026-12-02 20:23:17.995
291	bank:1e5hn847qstr:2:newmans own organics	1e5hn847qstr	Newman's Own Organics	newmans own organics	BANK	2	30	scraper	2026-12-02 20:23:17.995
292	bank:1e5hn847qstr:2:folgers classic roast	1e5hn847qstr	Folgers Classic Roast	folgers classic roast	BANK	2	30	scraper	2026-12-02 20:23:17.995
293	bank:1e5hn847qstr:3:cafe pilon	1e5hn847qstr	Café Pilon	cafe pilon	BANK	3	60	scraper	2026-12-02 20:23:17.995
294	bank:1e5hn847qstr:3:segafredo zanetti	1e5hn847qstr	Segafredo Zanetti	segafredo zanetti	BANK	3	60	scraper	2026-12-02 20:23:17.995
295	bank:1e5hn847qstr:3:vergnano	1e5hn847qstr	Vergnano	vergnano	BANK	3	60	scraper	2026-12-02 20:23:17.995
296	bank:1e5hn847qstr:3:caffe vergnano	1e5hn847qstr	Caffè Vergnano	caffe vergnano	BANK	3	60	scraper	2026-12-02 20:23:17.995
297	bank:1e5hn847qstr:3:kimbo	1e5hn847qstr	Kimbo	kimbo	BANK	3	60	scraper	2026-12-02 20:23:17.995
298	bank:1e5hn847qstr:3:musetti	1e5hn847qstr	Musetti	musetti	BANK	3	60	scraper	2026-12-02 20:23:17.995
299	bank:1e5hn847qstr:3:danesi	1e5hn847qstr	Danesi	danesi	BANK	3	60	scraper	2026-12-02 20:23:17.995
300	bank:1e5hn847qstr:3:molinari	1e5hn847qstr	Molinari	molinari	BANK	3	60	scraper	2026-12-02 20:23:17.995
301	bank:1e5hn847qstr:3:passalacqua	1e5hn847qstr	Passalacqua	passalacqua	BANK	3	60	scraper	2026-12-02 20:23:17.995
302	bank:1e5hn847qstr:3:danone coffee	1e5hn847qstr	Danone Coffee	danone coffee	BANK	3	60	scraper	2026-12-02 20:23:17.995
303	bank:1e5hn847qstr:4:boccia caffe	1e5hn847qstr	Boccia Caffè	boccia caffe	BANK	4	85	scraper	2026-12-02 20:23:17.995
304	bank:1e5hn847qstr:4:caffe molinari	1e5hn847qstr	Caffè Molinari	caffe molinari	BANK	4	85	scraper	2026-12-02 20:23:17.995
305	bank:1e5hn847qstr:4:caffe chicco doro	1e5hn847qstr	Caffè Chicco d'Oro	caffe chicco doro	BANK	4	85	scraper	2026-12-02 20:23:17.995
306	bank:1e5hn847qstr:4:caffe new york	1e5hn847qstr	Caffè New York	caffe new york	BANK	4	85	scraper	2026-12-02 20:23:17.995
307	bank:1e5hn847qstr:4:mokambo	1e5hn847qstr	Mokambo	mokambo	BANK	4	85	scraper	2026-12-02 20:23:17.995
308	bank:1e5hn847qstr:4:caffe la tazza doro	1e5hn847qstr	Caffè La Tazza d'Oro	caffe la tazza doro	BANK	4	85	scraper	2026-12-02 20:23:17.995
309	bank:1e5hn847qstr:4:caffe trieste	1e5hn847qstr	Caffè Trieste	caffe trieste	BANK	4	85	scraper	2026-12-02 20:23:17.995
310	bank:1e5hn847qstr:4:caffe diemme	1e5hn847qstr	Caffè Diemme	caffe diemme	BANK	4	85	scraper	2026-12-02 20:23:17.995
311	bank:1e5hn847qstr:4:caffe rivera	1e5hn847qstr	Caffè Rivera	caffe rivera	BANK	4	85	scraper	2026-12-02 20:23:17.995
312	bank:1e5hn847qstr:4:caffe vergnano 1882	1e5hn847qstr	Caffè Vergnano 1882	caffe vergnano 1882	BANK	4	85	scraper	2026-12-02 20:23:17.995
313	bank:1e5hn847qstr:5:torabika	1e5hn847qstr	Torabika	torabika	BANK	5	100	scraper	2026-12-02 20:23:17.995
314	bank:1e5hn847qstr:5:kapal api	1e5hn847qstr	Kapal Api	kapal api	BANK	5	100	scraper	2026-12-02 20:23:17.995
315	bank:1e5hn847qstr:5:abc coffee	1e5hn847qstr	ABC Coffee	abc coffee	BANK	5	100	scraper	2026-12-02 20:23:17.995
316	bank:1e5hn847qstr:5:bonka	1e5hn847qstr	Bonka	bonka	BANK	5	100	scraper	2026-12-02 20:23:17.995
317	bank:1e5hn847qstr:5:koffieboon	1e5hn847qstr	Koffieboon	koffieboon	BANK	5	100	scraper	2026-12-02 20:23:17.995
318	bank:1e5hn847qstr:5:cafe puro	1e5hn847qstr	Cafe Puro	cafe puro	BANK	5	100	scraper	2026-12-02 20:23:17.995
319	bank:1e5hn847qstr:5:kopiko 78	1e5hn847qstr	Kopiko 78	kopiko 78	BANK	5	100	scraper	2026-12-02 20:23:17.995
320	bank:1e5hn847qstr:5:oldtown white coffee	1e5hn847qstr	Oldtown White Coffee	oldtown white coffee	BANK	5	100	scraper	2026-12-02 20:23:17.995
321	bank:1e5hn847qstr:5:excelso	1e5hn847qstr	Excelso	excelso	BANK	5	100	scraper	2026-12-02 20:23:17.995
322	bank:1e5hn847qstr:5:bun coffee	1e5hn847qstr	Bun Coffee	bun coffee	BANK	5	100	scraper	2026-12-02 20:23:17.995
323	bank:1aifdgn8ccn8:0:sherlock holmes	1aifdgn8ccn8	Sherlock Holmes	sherlock holmes	BANK	0	10	scraper	2026-12-02 20:23:18.967
324	bank:1aifdgn8ccn8:0:columbo	1aifdgn8ccn8	Columbo	columbo	BANK	0	10	scraper	2026-12-02 20:23:18.967
325	bank:1aifdgn8ccn8:0:jessica fletcher	1aifdgn8ccn8	Jessica Fletcher	jessica fletcher	BANK	0	10	scraper	2026-12-02 20:23:18.967
326	bank:1aifdgn8ccn8:0:veronica mars	1aifdgn8ccn8	Veronica Mars	veronica mars	BANK	0	10	scraper	2026-12-02 20:23:18.967
327	bank:1aifdgn8ccn8:1:detective pikachu	1aifdgn8ccn8	Detective Pikachu	detective pikachu	BANK	1	15	scraper	2026-12-02 20:23:18.967
328	bank:1aifdgn8ccn8:1:adrian monk	1aifdgn8ccn8	Adrian Monk	adrian monk	BANK	1	15	scraper	2026-12-02 20:23:18.967
329	bank:1aifdgn8ccn8:1:william murdoch	1aifdgn8ccn8	William Murdoch	william murdoch	BANK	1	15	scraper	2026-12-02 20:23:18.967
330	bank:1aifdgn8ccn8:1:inspector gadget	1aifdgn8ccn8	Inspector Gadget	inspector gadget	BANK	1	15	scraper	2026-12-02 20:23:18.967
331	bank:1aifdgn8ccn8:1:jane rizzoli	1aifdgn8ccn8	Jane Rizzoli	jane rizzoli	BANK	1	15	scraper	2026-12-02 20:23:18.967
332	bank:1aifdgn8ccn8:1:luther	1aifdgn8ccn8	Luther	luther	BANK	1	15	scraper	2026-12-02 20:23:18.967
333	bank:1aifdgn8ccn8:1:jim rockford	1aifdgn8ccn8	Jim Rockford	jim rockford	BANK	1	15	scraper	2026-12-02 20:23:18.967
334	bank:1aifdgn8ccn8:1:nero wolfe	1aifdgn8ccn8	Nero Wolfe	nero wolfe	BANK	1	15	scraper	2026-12-02 20:23:18.967
335	bank:1aifdgn8ccn8:1:lynley	1aifdgn8ccn8	Lynley	lynley	BANK	1	15	scraper	2026-12-02 20:23:18.967
336	bank:1aifdgn8ccn8:1:harry bosch	1aifdgn8ccn8	Harry Bosch	harry bosch	BANK	1	15	scraper	2026-12-02 20:23:18.967
337	bank:1aifdgn8ccn8:2:kojak	1aifdgn8ccn8	Kojak	kojak	BANK	2	30	scraper	2026-12-02 20:23:18.967
338	bank:1aifdgn8ccn8:2:barnaby jones	1aifdgn8ccn8	Barnaby Jones	barnaby jones	BANK	2	30	scraper	2026-12-02 20:23:18.967
339	bank:1aifdgn8ccn8:2:the mentalist	1aifdgn8ccn8	The Mentalist	the mentalist	BANK	2	30	scraper	2026-12-02 20:23:18.967
340	bank:1aifdgn8ccn8:2:poirot	1aifdgn8ccn8	Poirot	poirot	BANK	2	30	scraper	2026-12-02 20:23:18.967
341	bank:1aifdgn8ccn8:2:miss marple	1aifdgn8ccn8	Miss Marple	miss marple	BANK	2	30	scraper	2026-12-02 20:23:18.967
342	bank:1aifdgn8ccn8:2:frank columbo	1aifdgn8ccn8	Frank Columbo	frank columbo	BANK	2	30	scraper	2026-12-02 20:23:18.967
343	bank:1aifdgn8ccn8:2:rizzoli and isles	1aifdgn8ccn8	Rizzoli and Isles	rizzoli and isles	BANK	2	30	scraper	2026-12-02 20:23:18.967
344	bank:1aifdgn8ccn8:2:ellery queen	1aifdgn8ccn8	Ellery Queen	ellery queen	BANK	2	30	scraper	2026-12-02 20:23:18.967
345	bank:1aifdgn8ccn8:2:tom barnaby	1aifdgn8ccn8	Tom Barnaby	tom barnaby	BANK	2	30	scraper	2026-12-02 20:23:18.967
346	bank:1aifdgn8ccn8:2:taggart	1aifdgn8ccn8	Taggart	taggart	BANK	2	30	scraper	2026-12-02 20:23:18.967
347	bank:1aifdgn8ccn8:3:mike hammer	1aifdgn8ccn8	Mike Hammer	mike hammer	BANK	3	60	scraper	2026-12-02 20:23:18.967
348	bank:1aifdgn8ccn8:3:charlie chan	1aifdgn8ccn8	Charlie Chan	charlie chan	BANK	3	60	scraper	2026-12-02 20:23:18.967
349	bank:1aifdgn8ccn8:3:banacek	1aifdgn8ccn8	Banacek	banacek	BANK	3	60	scraper	2026-12-02 20:23:18.967
350	bank:1aifdgn8ccn8:3:the equalizer	1aifdgn8ccn8	The Equalizer	the equalizer	BANK	3	60	scraper	2026-12-02 20:23:18.967
351	bank:1aifdgn8ccn8:3:nash bridges	1aifdgn8ccn8	Nash Bridges	nash bridges	BANK	3	60	scraper	2026-12-02 20:23:18.967
352	bank:1aifdgn8ccn8:3:cagney	1aifdgn8ccn8	Cagney	cagney	BANK	3	60	scraper	2026-12-02 20:23:18.967
353	bank:1aifdgn8ccn8:3:lacey	1aifdgn8ccn8	Lacey	lacey	BANK	3	60	scraper	2026-12-02 20:23:18.967
354	bank:1aifdgn8ccn8:3:christine cagney	1aifdgn8ccn8	Christine Cagney	christine cagney	BANK	3	60	scraper	2026-12-02 20:23:18.967
355	bank:1aifdgn8ccn8:3:mary beth lacey	1aifdgn8ccn8	Mary Beth Lacey	mary beth lacey	BANK	3	60	scraper	2026-12-02 20:23:18.967
356	bank:1aifdgn8ccn8:3:sledge hammer	1aifdgn8ccn8	Sledge Hammer	sledge hammer	BANK	3	60	scraper	2026-12-02 20:23:18.967
357	bank:1aifdgn8ccn8:4:van der valk	1aifdgn8ccn8	Van der Valk	van der valk	BANK	4	85	scraper	2026-12-02 20:23:18.967
358	bank:1aifdgn8ccn8:4:arsene lupin	1aifdgn8ccn8	Arsène Lupin	arsene lupin	BANK	4	85	scraper	2026-12-02 20:23:18.967
359	bank:1aifdgn8ccn8:4:mrs columbo	1aifdgn8ccn8	Mrs Columbo	mrs columbo	BANK	4	85	scraper	2026-12-02 20:23:18.967
360	bank:1aifdgn8ccn8:4:lord peter wimsey	1aifdgn8ccn8	Lord Peter Wimsey	lord peter wimsey	BANK	4	85	scraper	2026-12-02 20:23:18.967
361	bank:1aifdgn8ccn8:4:tony hill	1aifdgn8ccn8	Tony Hill	tony hill	BANK	4	85	scraper	2026-12-02 20:23:18.967
362	bank:1aifdgn8ccn8:4:clarice starling	1aifdgn8ccn8	Clarice Starling	clarice starling	BANK	4	85	scraper	2026-12-02 20:23:18.967
363	bank:1aifdgn8ccn8:4:doyle	1aifdgn8ccn8	Doyle	doyle	BANK	4	85	scraper	2026-12-02 20:23:18.967
364	bank:1aifdgn8ccn8:4:john rebus	1aifdgn8ccn8	John Rebus	john rebus	BANK	4	85	scraper	2026-12-02 20:23:18.967
365	bank:1aifdgn8ccn8:4:ruth calder	1aifdgn8ccn8	Ruth Calder	ruth calder	BANK	4	85	scraper	2026-12-02 20:23:18.967
366	bank:1aifdgn8ccn8:4:kavanagh	1aifdgn8ccn8	Kavanagh	kavanagh	BANK	4	85	scraper	2026-12-02 20:23:18.967
367	bank:1aifdgn8ccn8:5:the blue knight	1aifdgn8ccn8	The Blue Knight	the blue knight	BANK	5	100	scraper	2026-12-02 20:23:18.967
368	bank:1aifdgn8ccn8:5:harry o	1aifdgn8ccn8	Harry O	harry o	BANK	5	100	scraper	2026-12-02 20:23:18.967
369	bank:1aifdgn8ccn8:5:mcmillan	1aifdgn8ccn8	McMillan	mcmillan	BANK	5	100	scraper	2026-12-02 20:23:18.967
370	bank:1aifdgn8ccn8:5:tom thorne	1aifdgn8ccn8	Tom Thorne	tom thorne	BANK	5	100	scraper	2026-12-02 20:23:18.967
371	bank:1aifdgn8ccn8:5:dalziel	1aifdgn8ccn8	Dalziel	dalziel	BANK	5	100	scraper	2026-12-02 20:23:18.967
372	bank:1aifdgn8ccn8:5:pascoe	1aifdgn8ccn8	Pascoe	pascoe	BANK	5	100	scraper	2026-12-02 20:23:18.967
373	bank:1aifdgn8ccn8:5:roderick alleyn	1aifdgn8ccn8	Roderick Alleyn	roderick alleyn	BANK	5	100	scraper	2026-12-02 20:23:18.967
374	bank:1aifdgn8ccn8:5:father dowling	1aifdgn8ccn8	Father Dowling	father dowling	BANK	5	100	scraper	2026-12-02 20:23:18.967
375	bank:1aifdgn8ccn8:5:catherine cawood	1aifdgn8ccn8	Catherine Cawood	catherine cawood	BANK	5	100	scraper	2026-12-02 20:23:18.967
376	bank:1xmgfqnsbzjv:0:water	1xmgfqnsbzjv	Water	water	BANK	0	10	scraper	2026-12-02 20:24:27.341
377	bank:1xmgfqnsbzjv:0:coca cola	1xmgfqnsbzjv	Coca-Cola	coca cola	BANK	0	10	scraper	2026-12-02 20:24:27.341
378	bank:1xmgfqnsbzjv:0:pepsi	1xmgfqnsbzjv	Pepsi	pepsi	BANK	0	10	scraper	2026-12-02 20:24:27.341
379	bank:1xmgfqnsbzjv:0:sprite	1xmgfqnsbzjv	Sprite	sprite	BANK	0	10	scraper	2026-12-02 20:24:27.341
380	bank:1xmgfqnsbzjv:0:red bull	1xmgfqnsbzjv	Red Bull	red bull	BANK	0	10	scraper	2026-12-02 20:24:27.341
381	bank:1xmgfqnsbzjv:1:diet coke	1xmgfqnsbzjv	Diet Coke	diet coke	BANK	1	15	scraper	2026-12-02 20:24:27.341
382	bank:1xmgfqnsbzjv:1:coke zero	1xmgfqnsbzjv	Coke Zero	coke zero	BANK	1	15	scraper	2026-12-02 20:24:27.341
383	bank:1xmgfqnsbzjv:1:mountain dew	1xmgfqnsbzjv	Mountain Dew	mountain dew	BANK	1	15	scraper	2026-12-02 20:24:27.341
384	bank:1xmgfqnsbzjv:1:dr pepper	1xmgfqnsbzjv	Dr Pepper	dr pepper	BANK	1	15	scraper	2026-12-02 20:24:27.341
385	bank:1xmgfqnsbzjv:1:fanta	1xmgfqnsbzjv	Fanta	fanta	BANK	1	15	scraper	2026-12-02 20:24:27.341
386	bank:1xmgfqnsbzjv:1:7 up	1xmgfqnsbzjv	7 Up	7 up	BANK	1	15	scraper	2026-12-02 20:24:27.341
387	bank:1xmgfqnsbzjv:1:monster energy	1xmgfqnsbzjv	Monster Energy	monster energy	BANK	1	15	scraper	2026-12-02 20:24:27.341
388	bank:1xmgfqnsbzjv:1:gatorade	1xmgfqnsbzjv	Gatorade	gatorade	BANK	1	15	scraper	2026-12-02 20:24:27.341
389	bank:1xmgfqnsbzjv:1:a w root beer	1xmgfqnsbzjv	A&W Root Beer	a w root beer	BANK	1	15	scraper	2026-12-02 20:24:27.341
390	bank:1xmgfqnsbzjv:1:canada dry ginger ale	1xmgfqnsbzjv	Canada Dry Ginger Ale	canada dry ginger ale	BANK	1	15	scraper	2026-12-02 20:24:27.341
391	bank:1xmgfqnsbzjv:2:schweppes	1xmgfqnsbzjv	Schweppes	schweppes	BANK	2	30	scraper	2026-12-02 20:24:27.341
392	bank:1xmgfqnsbzjv:2:root beer	1xmgfqnsbzjv	Root Beer	root beer	BANK	2	30	scraper	2026-12-02 20:24:27.341
393	bank:1xmgfqnsbzjv:2:cream soda	1xmgfqnsbzjv	Cream Soda	cream soda	BANK	2	30	scraper	2026-12-02 20:24:27.341
394	bank:1xmgfqnsbzjv:2:seltzer	1xmgfqnsbzjv	Seltzer	seltzer	BANK	2	30	scraper	2026-12-02 20:24:27.341
395	bank:1xmgfqnsbzjv:2:lacroix	1xmgfqnsbzjv	LaCroix	lacroix	BANK	2	30	scraper	2026-12-02 20:24:27.341
396	bank:1xmgfqnsbzjv:2:perrier	1xmgfqnsbzjv	Perrier	perrier	BANK	2	30	scraper	2026-12-02 20:24:27.341
397	bank:1xmgfqnsbzjv:2:san pellegrino	1xmgfqnsbzjv	San Pellegrino	san pellegrino	BANK	2	30	scraper	2026-12-02 20:24:27.341
398	bank:1xmgfqnsbzjv:2:v8	1xmgfqnsbzjv	V8	v8	BANK	2	30	scraper	2026-12-02 20:24:27.341
399	bank:1xmgfqnsbzjv:2:arizona iced tea	1xmgfqnsbzjv	Arizona Iced Tea	arizona iced tea	BANK	2	30	scraper	2026-12-02 20:24:27.341
400	bank:1xmgfqnsbzjv:2:lipton iced tea	1xmgfqnsbzjv	Lipton Iced Tea	lipton iced tea	BANK	2	30	scraper	2026-12-02 20:24:27.341
401	bank:1xmgfqnsbzjv:3:driftwood beer	1xmgfqnsbzjv	Driftwood Beer	driftwood beer	BANK	3	60	scraper	2026-12-02 20:24:27.341
402	bank:1xmgfqnsbzjv:3:tsingtao	1xmgfqnsbzjv	Tsingtao	tsingtao	BANK	3	60	scraper	2026-12-02 20:24:27.341
403	bank:1xmgfqnsbzjv:3:amstel light	1xmgfqnsbzjv	Amstel Light	amstel light	BANK	3	60	scraper	2026-12-02 20:24:27.341
404	bank:1xmgfqnsbzjv:3:miller genuine draft	1xmgfqnsbzjv	Miller Genuine Draft	miller genuine draft	BANK	3	60	scraper	2026-12-02 20:24:27.341
405	bank:1xmgfqnsbzjv:3:old milwaukee	1xmgfqnsbzjv	Old Milwaukee	old milwaukee	BANK	3	60	scraper	2026-12-02 20:24:27.341
406	bank:1xmgfqnsbzjv:3:rainier beer	1xmgfqnsbzjv	Rainier Beer	rainier beer	BANK	3	60	scraper	2026-12-02 20:24:27.341
407	bank:1xmgfqnsbzjv:3:olympia beer	1xmgfqnsbzjv	Olympia Beer	olympia beer	BANK	3	60	scraper	2026-12-02 20:24:27.341
408	bank:1xmgfqnsbzjv:3:schlitz	1xmgfqnsbzjv	Schlitz	schlitz	BANK	3	60	scraper	2026-12-02 20:24:27.341
409	bank:1xmgfqnsbzjv:3:hamms	1xmgfqnsbzjv	Hamm's	hamms	BANK	3	60	scraper	2026-12-02 20:24:27.341
410	bank:1xmgfqnsbzjv:3:narragansett	1xmgfqnsbzjv	Narragansett	narragansett	BANK	3	60	scraper	2026-12-02 20:24:27.341
411	bank:1xmgfqnsbzjv:4:arnold palmer	1xmgfqnsbzjv	Arnold Palmer	arnold palmer	BANK	4	85	scraper	2026-12-02 20:24:27.341
412	bank:1xmgfqnsbzjv:4:peace tea	1xmgfqnsbzjv	Peace Tea	peace tea	BANK	4	85	scraper	2026-12-02 20:24:27.341
413	bank:1xmgfqnsbzjv:4:gold peak tea	1xmgfqnsbzjv	Gold Peak Tea	gold peak tea	BANK	4	85	scraper	2026-12-02 20:24:27.341
414	bank:1xmgfqnsbzjv:4:honest tea	1xmgfqnsbzjv	Honest Tea	honest tea	BANK	4	85	scraper	2026-12-02 20:24:27.341
415	bank:1xmgfqnsbzjv:4:pure leaf	1xmgfqnsbzjv	Pure Leaf	pure leaf	BANK	4	85	scraper	2026-12-02 20:24:27.341
416	bank:1xmgfqnsbzjv:4:aloe drink	1xmgfqnsbzjv	Aloe Drink	aloe drink	BANK	4	85	scraper	2026-12-02 20:24:27.341
417	bank:1xmgfqnsbzjv:4:calpico	1xmgfqnsbzjv	Calpico	calpico	BANK	4	85	scraper	2026-12-02 20:24:27.341
418	bank:1xmgfqnsbzjv:4:ibc root beer	1xmgfqnsbzjv	IBC Root Beer	ibc root beer	BANK	4	85	scraper	2026-12-02 20:24:27.341
419	bank:1xmgfqnsbzjv:4:virgils root beer	1xmgfqnsbzjv	Virgil's Root Beer	virgils root beer	BANK	4	85	scraper	2026-12-02 20:24:27.341
420	bank:1xmgfqnsbzjv:4:jones soda	1xmgfqnsbzjv	Jones Soda	jones soda	BANK	4	85	scraper	2026-12-02 20:24:27.341
421	bank:1xmgfqnsbzjv:5:canned kava drink	1xmgfqnsbzjv	Canned Kava Drink	canned kava drink	BANK	5	100	scraper	2026-12-02 20:24:27.341
422	bank:1xmgfqnsbzjv:5:canned krating daeng	1xmgfqnsbzjv	Canned Krating Daeng	canned krating daeng	BANK	5	100	scraper	2026-12-02 20:24:27.341
423	bank:1xmgfqnsbzjv:5:canned m 150	1xmgfqnsbzjv	Canned M-150	canned m 150	BANK	5	100	scraper	2026-12-02 20:24:27.341
424	bank:1xmgfqnsbzjv:5:canned shark energy	1xmgfqnsbzjv	Canned Shark Energy	canned shark energy	BANK	5	100	scraper	2026-12-02 20:24:27.341
425	bank:1xmgfqnsbzjv:5:canned game fuel	1xmgfqnsbzjv	Canned Game Fuel	canned game fuel	BANK	5	100	scraper	2026-12-02 20:24:27.341
426	bank:1xmgfqnsbzjv:5:canned spike shooter	1xmgfqnsbzjv	Canned Spike Shooter	canned spike shooter	BANK	5	100	scraper	2026-12-02 20:24:27.341
427	bank:1xmgfqnsbzjv:5:canned hiball energy	1xmgfqnsbzjv	Canned Hiball Energy	canned hiball energy	BANK	5	100	scraper	2026-12-02 20:24:27.341
428	bank:1xmgfqnsbzjv:5:canned guru energy	1xmgfqnsbzjv	Canned Guru Energy	canned guru energy	BANK	5	100	scraper	2026-12-02 20:24:27.341
429	bank:1xmgfqnsbzjv:5:canned xyience	1xmgfqnsbzjv	Canned Xyience	canned xyience	BANK	5	100	scraper	2026-12-02 20:24:27.341
430	bank:1xmgfqnsbzjv:5:canned drift energy	1xmgfqnsbzjv	Canned Drift Energy	canned drift energy	BANK	5	100	scraper	2026-12-02 20:24:27.341
431	bank:7103a4d4128d:0:hair	7103a4d4128d	Hair	hair	BANK	0	10	scraper	2026-12-02 20:24:28.194
432	bank:7103a4d4128d:0:thread	7103a4d4128d	Thread	thread	BANK	0	10	scraper	2026-12-02 20:24:28.194
433	bank:7103a4d4128d:0:floss	7103a4d4128d	Floss	floss	BANK	0	10	scraper	2026-12-02 20:24:28.194
434	bank:7103a4d4128d:0:yarn	7103a4d4128d	Yarn	yarn	BANK	0	10	scraper	2026-12-02 20:24:28.194
435	bank:7103a4d4128d:0:string	7103a4d4128d	String	string	BANK	0	10	scraper	2026-12-02 20:24:28.194
436	bank:7103a4d4128d:0:rope	7103a4d4128d	Rope	rope	BANK	0	10	scraper	2026-12-02 20:24:28.194
437	bank:7103a4d4128d:0:jump rope	7103a4d4128d	Jump Rope	jump rope	BANK	0	10	scraper	2026-12-02 20:24:28.194
438	bank:7103a4d4128d:0:extension cord	7103a4d4128d	Extension Cord	extension cord	BANK	0	10	scraper	2026-12-02 20:24:28.194
439	bank:7103a4d4128d:0:charging cable	7103a4d4128d	Charging Cable	charging cable	BANK	0	10	scraper	2026-12-02 20:24:28.194
440	bank:7103a4d4128d:0:earbuds	7103a4d4128d	Earbuds	earbuds	BANK	0	10	scraper	2026-12-02 20:24:28.194
441	bank:7103a4d4128d:1:wig	7103a4d4128d	Wig	wig	BANK	1	15	scraper	2026-12-02 20:24:28.194
442	bank:7103a4d4128d:1:hair extensions	7103a4d4128d	Hair Extensions	hair extensions	BANK	1	15	scraper	2026-12-02 20:24:28.194
443	bank:7103a4d4128d:1:ponytail	7103a4d4128d	Ponytail	ponytail	BANK	1	15	scraper	2026-12-02 20:24:28.194
444	bank:7103a4d4128d:1:braid	7103a4d4128d	Braid	braid	BANK	1	15	scraper	2026-12-02 20:24:28.194
445	bank:7103a4d4128d:1:beard	7103a4d4128d	Beard	beard	BANK	1	15	scraper	2026-12-02 20:24:28.194
446	bank:7103a4d4128d:1:doll hair	7103a4d4128d	Doll Hair	doll hair	BANK	1	15	scraper	2026-12-02 20:24:28.194
447	bank:7103a4d4128d:1:wool	7103a4d4128d	Wool	wool	BANK	1	15	scraper	2026-12-02 20:24:28.194
448	bank:7103a4d4128d:1:sewing thread	7103a4d4128d	Sewing Thread	sewing thread	BANK	1	15	scraper	2026-12-02 20:24:28.194
449	bank:7103a4d4128d:1:embroidery thread	7103a4d4128d	Embroidery Thread	embroidery thread	BANK	1	15	scraper	2026-12-02 20:24:28.194
450	bank:7103a4d4128d:1:dental floss	7103a4d4128d	Dental Floss	dental floss	BANK	1	15	scraper	2026-12-02 20:24:28.194
451	bank:7103a4d4128d:2:hairpiece	7103a4d4128d	Hairpiece	hairpiece	BANK	2	30	scraper	2026-12-02 20:24:28.194
452	bank:7103a4d4128d:2:mane	7103a4d4128d	Mane	mane	BANK	2	30	scraper	2026-12-02 20:24:28.194
453	bank:7103a4d4128d:2:embroidery floss	7103a4d4128d	Embroidery Floss	embroidery floss	BANK	2	30	scraper	2026-12-02 20:24:28.194
454	bank:7103a4d4128d:2:led strip	7103a4d4128d	LED Strip	led strip	BANK	2	30	scraper	2026-12-02 20:24:28.194
455	bank:7103a4d4128d:2:horse reins	7103a4d4128d	Horse Reins	horse reins	BANK	2	30	scraper	2026-12-02 20:24:28.194
456	bank:7103a4d4128d:2:bridle	7103a4d4128d	Bridle	bridle	BANK	2	30	scraper	2026-12-02 20:24:28.194
457	bank:7103a4d4128d:2:pet harness	7103a4d4128d	Pet Harness	pet harness	BANK	2	30	scraper	2026-12-02 20:24:28.194
458	bank:7103a4d4128d:2:lanyard	7103a4d4128d	Lanyard	lanyard	BANK	2	30	scraper	2026-12-02 20:24:28.194
459	bank:7103a4d4128d:2:corset laces	7103a4d4128d	Corset Laces	corset laces	BANK	2	30	scraper	2026-12-02 20:24:28.194
460	bank:7103a4d4128d:2:suspenders	7103a4d4128d	Suspenders	suspenders	BANK	2	30	scraper	2026-12-02 20:24:28.194
461	bank:7103a4d4128d:3:horse tail	7103a4d4128d	Horse Tail	horse tail	BANK	3	60	scraper	2026-12-02 20:24:28.194
462	bank:7103a4d4128d:3:climbing rope	7103a4d4128d	Climbing Rope	climbing rope	BANK	3	60	scraper	2026-12-02 20:24:28.194
463	bank:7103a4d4128d:3:rope light	7103a4d4128d	Rope Light	rope light	BANK	3	60	scraper	2026-12-02 20:24:28.194
464	bank:7103a4d4128d:3:parachute cord	7103a4d4128d	Parachute Cord	parachute cord	BANK	3	60	scraper	2026-12-02 20:24:28.194
465	bank:7103a4d4128d:3:paracord	7103a4d4128d	Paracord	paracord	BANK	3	60	scraper	2026-12-02 20:24:28.194
466	bank:7103a4d4128d:3:anklet	7103a4d4128d	Anklet	anklet	BANK	3	60	scraper	2026-12-02 20:24:28.194
467	bank:7103a4d4128d:3:prayer beads	7103a4d4128d	Prayer Beads	prayer beads	BANK	3	60	scraper	2026-12-02 20:24:28.194
468	bank:7103a4d4128d:3:mala beads	7103a4d4128d	Mala Beads	mala beads	BANK	3	60	scraper	2026-12-02 20:24:28.194
469	bank:7103a4d4128d:3:watch chain	7103a4d4128d	Watch Chain	watch chain	BANK	3	60	scraper	2026-12-02 20:24:28.194
470	bank:7103a4d4128d:3:sash	7103a4d4128d	Sash	sash	BANK	3	60	scraper	2026-12-02 20:24:28.194
471	bank:7103a4d4128d:5:cast net	7103a4d4128d	Cast Net	cast net	BANK	5	100	scraper	2026-12-02 20:24:28.194
472	bank:7103a4d4128d:5:lunge line	7103a4d4128d	Lunge Line	lunge line	BANK	5	100	scraper	2026-12-02 20:24:28.194
473	bank:7103a4d4128d:5:siphon hose	7103a4d4128d	Siphon Hose	siphon hose	BANK	5	100	scraper	2026-12-02 20:24:28.194
474	bank:7103a4d4128d:5:parachute lines	7103a4d4128d	Parachute Lines	parachute lines	BANK	5	100	scraper	2026-12-02 20:24:28.194
475	bank:7103a4d4128d:5:camera film	7103a4d4128d	Camera Film	camera film	BANK	5	100	scraper	2026-12-02 20:24:28.194
476	bank:7103a4d4128d:5:nebulizer tubing	7103a4d4128d	Nebulizer Tubing	nebulizer tubing	BANK	5	100	scraper	2026-12-02 20:24:28.194
477	bank:7103a4d4128d:5:warp threads	7103a4d4128d	Warp Threads	warp threads	BANK	5	100	scraper	2026-12-02 20:24:28.194
478	bank:1gk9zn9g52o2:0:rolex	1gk9zn9g52o2	Rolex	rolex	BANK	0	10	scraper	2026-12-02 20:24:29.415
479	bank:1gk9zn9g52o2:0:casio	1gk9zn9g52o2	Casio	casio	BANK	0	10	scraper	2026-12-02 20:24:29.415
480	bank:1gk9zn9g52o2:0:seiko	1gk9zn9g52o2	Seiko	seiko	BANK	0	10	scraper	2026-12-02 20:24:29.415
481	bank:1gk9zn9g52o2:0:timex	1gk9zn9g52o2	Timex	timex	BANK	0	10	scraper	2026-12-02 20:24:29.415
482	bank:1gk9zn9g52o2:0:omega	1gk9zn9g52o2	Omega	omega	BANK	0	10	scraper	2026-12-02 20:24:29.415
483	bank:1gk9zn9g52o2:1:citizen	1gk9zn9g52o2	Citizen	citizen	BANK	1	15	scraper	2026-12-02 20:24:29.415
484	bank:1gk9zn9g52o2:1:tag heuer	1gk9zn9g52o2	TAG Heuer	tag heuer	BANK	1	15	scraper	2026-12-02 20:24:29.415
485	bank:1gk9zn9g52o2:1:patek philippe	1gk9zn9g52o2	Patek Philippe	patek philippe	BANK	1	15	scraper	2026-12-02 20:24:29.415
486	bank:1gk9zn9g52o2:1:longines	1gk9zn9g52o2	Longines	longines	BANK	1	15	scraper	2026-12-02 20:24:29.415
487	bank:1gk9zn9g52o2:1:bulova	1gk9zn9g52o2	Bulova	bulova	BANK	1	15	scraper	2026-12-02 20:24:29.415
488	bank:1gk9zn9g52o2:1:cartier	1gk9zn9g52o2	Cartier	cartier	BANK	1	15	scraper	2026-12-02 20:24:29.415
489	bank:1gk9zn9g52o2:1:garmin	1gk9zn9g52o2	Garmin	garmin	BANK	1	15	scraper	2026-12-02 20:24:29.415
490	bank:1gk9zn9g52o2:1:swatch	1gk9zn9g52o2	Swatch	swatch	BANK	1	15	scraper	2026-12-02 20:24:29.415
491	bank:1gk9zn9g52o2:1:breitling	1gk9zn9g52o2	Breitling	breitling	BANK	1	15	scraper	2026-12-02 20:24:29.415
492	bank:1gk9zn9g52o2:1:tissot	1gk9zn9g52o2	Tissot	tissot	BANK	1	15	scraper	2026-12-02 20:24:29.415
493	bank:1gk9zn9g52o2:2:hamilton	1gk9zn9g52o2	Hamilton	hamilton	BANK	2	30	scraper	2026-12-02 20:24:29.415
494	bank:1gk9zn9g52o2:2:tudor	1gk9zn9g52o2	Tudor	tudor	BANK	2	30	scraper	2026-12-02 20:24:29.415
495	bank:1gk9zn9g52o2:2:fossil	1gk9zn9g52o2	Fossil	fossil	BANK	2	30	scraper	2026-12-02 20:24:29.415
496	bank:1gk9zn9g52o2:2:michael kors	1gk9zn9g52o2	Michael Kors	michael kors	BANK	2	30	scraper	2026-12-02 20:24:29.415
497	bank:1gk9zn9g52o2:2:movado	1gk9zn9g52o2	Movado	movado	BANK	2	30	scraper	2026-12-02 20:24:29.415
498	bank:1gk9zn9g52o2:2:invicta	1gk9zn9g52o2	Invicta	invicta	BANK	2	30	scraper	2026-12-02 20:24:29.415
499	bank:1gk9zn9g52o2:2:suunto	1gk9zn9g52o2	Suunto	suunto	BANK	2	30	scraper	2026-12-02 20:24:29.415
500	bank:1gk9zn9g52o2:2:orient	1gk9zn9g52o2	Orient	orient	BANK	2	30	scraper	2026-12-02 20:24:29.415
501	bank:1gk9zn9g52o2:2:grand seiko	1gk9zn9g52o2	Grand Seiko	grand seiko	BANK	2	30	scraper	2026-12-02 20:24:29.415
502	bank:1gk9zn9g52o2:2:iwc	1gk9zn9g52o2	IWC	iwc	BANK	2	30	scraper	2026-12-02 20:24:29.415
503	bank:1gk9zn9g52o2:3:rado	1gk9zn9g52o2	Rado	rado	BANK	3	60	scraper	2026-12-02 20:24:29.415
504	bank:1gk9zn9g52o2:3:mido	1gk9zn9g52o2	Mido	mido	BANK	3	60	scraper	2026-12-02 20:24:29.415
505	bank:1gk9zn9g52o2:3:zenith	1gk9zn9g52o2	Zenith	zenith	BANK	3	60	scraper	2026-12-02 20:24:29.415
506	bank:1gk9zn9g52o2:3:oris	1gk9zn9g52o2	Oris	oris	BANK	3	60	scraper	2026-12-02 20:24:29.415
507	bank:1gk9zn9g52o2:3:raymond weil	1gk9zn9g52o2	Raymond Weil	raymond weil	BANK	3	60	scraper	2026-12-02 20:24:29.415
508	bank:1gk9zn9g52o2:3:maurice lacroix	1gk9zn9g52o2	Maurice Lacroix	maurice lacroix	BANK	3	60	scraper	2026-12-02 20:24:29.415
509	bank:1gk9zn9g52o2:3:alpina	1gk9zn9g52o2	Alpina	alpina	BANK	3	60	scraper	2026-12-02 20:24:29.415
510	bank:1gk9zn9g52o2:3:concord	1gk9zn9g52o2	Concord	concord	BANK	3	60	scraper	2026-12-02 20:24:29.415
511	bank:1gk9zn9g52o2:3:edox	1gk9zn9g52o2	Edox	edox	BANK	3	60	scraper	2026-12-02 20:24:29.415
512	bank:1gk9zn9g52o2:3:fortis	1gk9zn9g52o2	Fortis	fortis	BANK	3	60	scraper	2026-12-02 20:24:29.415
513	bank:1gk9zn9g52o2:4:credor	1gk9zn9g52o2	Credor	credor	BANK	4	85	scraper	2026-12-02 20:24:29.415
514	bank:1gk9zn9g52o2:4:kurono tokyo	1gk9zn9g52o2	Kurono Tokyo	kurono tokyo	BANK	4	85	scraper	2026-12-02 20:24:29.415
515	bank:1gk9zn9g52o2:4:h moser cie	1gk9zn9g52o2	H. Moser & Cie.	h moser cie	BANK	4	85	scraper	2026-12-02 20:24:29.415
516	bank:1gk9zn9g52o2:4:ulysse nardin	1gk9zn9g52o2	Ulysse Nardin	ulysse nardin	BANK	4	85	scraper	2026-12-02 20:24:29.415
517	bank:1gk9zn9g52o2:4:vertu	1gk9zn9g52o2	Vertu	vertu	BANK	4	85	scraper	2026-12-02 20:24:29.415
518	bank:1gk9zn9g52o2:4:halios	1gk9zn9g52o2	Halios	halios	BANK	4	85	scraper	2026-12-02 20:24:29.415
519	bank:1gk9zn9g52o2:4:traska	1gk9zn9g52o2	Traska	traska	BANK	4	85	scraper	2026-12-02 20:24:29.415
520	bank:1gk9zn9g52o2:4:vertex	1gk9zn9g52o2	Vertex	vertex	BANK	4	85	scraper	2026-12-02 20:24:29.415
521	bank:1gk9zn9g52o2:4:gruen	1gk9zn9g52o2	Gruen	gruen	BANK	4	85	scraper	2026-12-02 20:24:29.415
522	bank:1gk9zn9g52o2:4:gallet	1gk9zn9g52o2	Gallet	gallet	BANK	4	85	scraper	2026-12-02 20:24:29.415
523	bank:1gk9zn9g52o2:5:greubel forsey	1gk9zn9g52o2	Greubel Forsey	greubel forsey	BANK	5	100	scraper	2026-12-02 20:24:29.415
524	bank:1gk9zn9g52o2:5:de bethune	1gk9zn9g52o2	De Bethune	de bethune	BANK	5	100	scraper	2026-12-02 20:24:29.415
525	bank:1gk9zn9g52o2:5:urwerk	1gk9zn9g52o2	Urwerk	urwerk	BANK	5	100	scraper	2026-12-02 20:24:29.415
526	bank:1gk9zn9g52o2:5:romain jerome	1gk9zn9g52o2	Romain Jerome	romain jerome	BANK	5	100	scraper	2026-12-02 20:24:29.415
527	bank:1gk9zn9g52o2:5:mb f	1gk9zn9g52o2	MB&F	mb f	BANK	5	100	scraper	2026-12-02 20:24:29.415
528	bank:1gk9zn9g52o2:5:kari voutilainen	1gk9zn9g52o2	Kari Voutilainen	kari voutilainen	BANK	5	100	scraper	2026-12-02 20:24:29.415
529	bank:1gk9zn9g52o2:5:roger w smith	1gk9zn9g52o2	Roger W. Smith	roger w smith	BANK	5	100	scraper	2026-12-02 20:24:29.415
530	bank:1gk9zn9g52o2:5:philippe dufour	1gk9zn9g52o2	Philippe Dufour	philippe dufour	BANK	5	100	scraper	2026-12-02 20:24:29.415
531	bank:1gk9zn9g52o2:5:hautlence	1gk9zn9g52o2	Hautlence	hautlence	BANK	5	100	scraper	2026-12-02 20:24:29.415
532	bank:1gk9zn9g52o2:5:konstantin chaykin	1gk9zn9g52o2	Konstantin Chaykin	konstantin chaykin	BANK	5	100	scraper	2026-12-02 20:24:29.415
533	bank:ec85a8b8c025:0:keys	ec85a8b8c025	Keys	keys	BANK	0	10	scraper	2026-12-02 20:24:30.127
534	bank:ec85a8b8c025:0:keychain	ec85a8b8c025	Keychain	keychain	BANK	0	10	scraper	2026-12-02 20:24:30.127
535	bank:ec85a8b8c025:0:buckle	ec85a8b8c025	Buckle	buckle	BANK	0	10	scraper	2026-12-02 20:24:30.127
536	bank:ec85a8b8c025:0:tool	ec85a8b8c025	Tool	tool	BANK	0	10	scraper	2026-12-02 20:24:30.127
537	bank:ec85a8b8c025:1:keyring	ec85a8b8c025	Keyring	keyring	BANK	1	15	scraper	2026-12-02 20:24:30.127
538	bank:ec85a8b8c025:1:key ring	ec85a8b8c025	Key Ring	key ring	BANK	1	15	scraper	2026-12-02 20:24:30.127
539	bank:ec85a8b8c025:1:phone	ec85a8b8c025	Phone	phone	BANK	1	15	scraper	2026-12-02 20:24:30.127
540	bank:ec85a8b8c025:1:radio	ec85a8b8c025	Radio	radio	BANK	1	15	scraper	2026-12-02 20:24:30.127
541	bank:ec85a8b8c025:1:tape measure	ec85a8b8c025	Tape Measure	tape measure	BANK	1	15	scraper	2026-12-02 20:24:30.127
542	bank:ec85a8b8c025:1:phone holster	ec85a8b8c025	Phone Holster	phone holster	BANK	1	15	scraper	2026-12-02 20:24:30.127
543	bank:ec85a8b8c025:1:microphone	ec85a8b8c025	Microphone	microphone	BANK	1	15	scraper	2026-12-02 20:24:30.127
544	bank:ec85a8b8c025:1:pocketknife	ec85a8b8c025	Pocketknife	pocketknife	BANK	1	15	scraper	2026-12-02 20:24:30.127
545	bank:ec85a8b8c025:1:multitool	ec85a8b8c025	Multitool	multitool	BANK	1	15	scraper	2026-12-02 20:24:30.127
546	bank:ec85a8b8c025:1:holster	ec85a8b8c025	Holster	holster	BANK	1	15	scraper	2026-12-02 20:24:30.127
547	bank:ec85a8b8c025:2:flashlight	ec85a8b8c025	Flashlight	flashlight	BANK	2	30	scraper	2026-12-02 20:24:30.127
548	bank:ec85a8b8c025:2:tool pouch	ec85a8b8c025	Tool Pouch	tool pouch	BANK	2	30	scraper	2026-12-02 20:24:30.127
549	bank:ec85a8b8c025:2:walkie talkie	ec85a8b8c025	Walkie-Talkie	walkie talkie	BANK	2	30	scraper	2026-12-02 20:24:30.127
550	bank:ec85a8b8c025:2:id badge	ec85a8b8c025	ID Badge	id badge	BANK	2	30	scraper	2026-12-02 20:24:30.127
551	bank:ec85a8b8c025:2:belt clip	ec85a8b8c025	Belt Clip	belt clip	BANK	2	30	scraper	2026-12-02 20:24:30.127
552	bank:ec85a8b8c025:2:knife sheath	ec85a8b8c025	Knife Sheath	knife sheath	BANK	2	30	scraper	2026-12-02 20:24:30.127
553	bank:ec85a8b8c025:2:pager	ec85a8b8c025	Pager	pager	BANK	2	30	scraper	2026-12-02 20:24:30.127
554	bank:ec85a8b8c025:2:tool holder	ec85a8b8c025	Tool Holder	tool holder	BANK	2	30	scraper	2026-12-02 20:24:30.127
555	bank:ec85a8b8c025:2:phone case	ec85a8b8c025	Phone Case	phone case	BANK	2	30	scraper	2026-12-02 20:24:30.127
556	bank:ec85a8b8c025:2:body camera	ec85a8b8c025	Body Camera	body camera	BANK	2	30	scraper	2026-12-02 20:24:30.127
557	bank:ec85a8b8c025:3:key reel	ec85a8b8c025	Key Reel	key reel	BANK	3	60	scraper	2026-12-02 20:24:30.127
558	bank:ec85a8b8c025:3:radio holster	ec85a8b8c025	Radio Holster	radio holster	BANK	3	60	scraper	2026-12-02 20:24:30.127
616	bank:bf6e3f034965:3:rv key	bf6e3f034965	RV Key	rv key	BANK	3	60	scraper	2026-12-02 20:24:31.096
559	bank:ec85a8b8c025:3:speaker microphone	ec85a8b8c025	Speaker Microphone	speaker microphone	BANK	3	60	scraper	2026-12-02 20:24:30.127
560	bank:ec85a8b8c025:3:action camera	ec85a8b8c025	Action Camera	action camera	BANK	3	60	scraper	2026-12-02 20:24:30.127
561	bank:ec85a8b8c025:3:binoculars	ec85a8b8c025	Binoculars	binoculars	BANK	3	60	scraper	2026-12-02 20:24:30.127
562	bank:ec85a8b8c025:3:handheld gps	ec85a8b8c025	Handheld GPS	handheld gps	BANK	3	60	scraper	2026-12-02 20:24:30.127
563	bank:ec85a8b8c025:3:power bank	ec85a8b8c025	Power Bank	power bank	BANK	3	60	scraper	2026-12-02 20:24:30.127
564	bank:ec85a8b8c025:3:laser measure	ec85a8b8c025	Laser Measure	laser measure	BANK	3	60	scraper	2026-12-02 20:24:30.127
565	bank:ec85a8b8c025:3:wire cutters	ec85a8b8c025	Wire Cutters	wire cutters	BANK	3	60	scraper	2026-12-02 20:24:30.127
566	bank:ec85a8b8c025:3:folding saw	ec85a8b8c025	Folding Saw	folding saw	BANK	3	60	scraper	2026-12-02 20:24:30.127
567	bank:ec85a8b8c025:4:belay device	ec85a8b8c025	Belay Device	belay device	BANK	4	85	scraper	2026-12-02 20:24:30.127
568	bank:ec85a8b8c025:4:fishing net	ec85a8b8c025	Fishing Net	fishing net	BANK	4	85	scraper	2026-12-02 20:24:30.127
569	bank:ec85a8b8c025:4:helmet clip	ec85a8b8c025	Helmet Clip	helmet clip	BANK	4	85	scraper	2026-12-02 20:24:30.127
570	bank:ec85a8b8c025:4:earplug case	ec85a8b8c025	Earplug Case	earplug case	BANK	4	85	scraper	2026-12-02 20:24:30.127
571	bank:ec85a8b8c025:4:fly box	ec85a8b8c025	Fly Box	fly box	BANK	4	85	scraper	2026-12-02 20:24:30.127
572	bank:ec85a8b8c025:4:line cutter	ec85a8b8c025	Line Cutter	line cutter	BANK	4	85	scraper	2026-12-02 20:24:30.127
573	bank:ec85a8b8c025:4:zip tie holder	ec85a8b8c025	Zip Tie Holder	zip tie holder	BANK	4	85	scraper	2026-12-02 20:24:30.127
574	bank:ec85a8b8c025:4:ticket pouch	ec85a8b8c025	Ticket Pouch	ticket pouch	BANK	4	85	scraper	2026-12-02 20:24:30.127
575	bank:ec85a8b8c025:4:collapsible dog bowl	ec85a8b8c025	Collapsible Dog Bowl	collapsible dog bowl	BANK	4	85	scraper	2026-12-02 20:24:30.127
576	bank:ec85a8b8c025:4:memory card case	ec85a8b8c025	Memory Card Case	memory card case	BANK	4	85	scraper	2026-12-02 20:24:30.127
577	bank:ec85a8b8c025:5:satellite messenger	ec85a8b8c025	Satellite Messenger	satellite messenger	BANK	5	100	scraper	2026-12-02 20:24:30.127
578	bank:ec85a8b8c025:5:continuous glucose monitor receiver	ec85a8b8c025	Continuous Glucose Monitor Receiver	continuous glucose monitor receiver	BANK	5	100	scraper	2026-12-02 20:24:30.127
579	bank:ec85a8b8c025:5:ice screw holder	ec85a8b8c025	Ice Screw Holder	ice screw holder	BANK	5	100	scraper	2026-12-02 20:24:30.127
580	bank:ec85a8b8c025:5:archery release aid	ec85a8b8c025	Archery Release Aid	archery release aid	BANK	5	100	scraper	2026-12-02 20:24:30.127
581	bank:ec85a8b8c025:5:ticket punch	ec85a8b8c025	Ticket Punch	ticket punch	BANK	5	100	scraper	2026-12-02 20:24:30.127
582	bank:ec85a8b8c025:5:dog training clicker	ec85a8b8c025	Dog Training Clicker	dog training clicker	BANK	5	100	scraper	2026-12-02 20:24:30.127
583	bank:ec85a8b8c025:5:rangefinder case	ec85a8b8c025	Rangefinder Case	rangefinder case	BANK	5	100	scraper	2026-12-02 20:24:30.127
584	bank:ec85a8b8c025:5:film canister	ec85a8b8c025	Film Canister	film canister	BANK	5	100	scraper	2026-12-02 20:24:30.127
585	bank:bf6e3f034965:0:key	bf6e3f034965	Key	key	BANK	0	10	scraper	2026-12-02 20:24:31.096
586	bank:bf6e3f034965:0:house key	bf6e3f034965	House Key	house key	BANK	0	10	scraper	2026-12-02 20:24:31.096
587	bank:bf6e3f034965:0:car key	bf6e3f034965	Car Key	car key	BANK	0	10	scraper	2026-12-02 20:24:31.096
588	bank:bf6e3f034965:0:spare key	bf6e3f034965	Spare Key	spare key	BANK	0	10	scraper	2026-12-02 20:24:31.096
589	bank:bf6e3f034965:0:remote key fob	bf6e3f034965	Remote Key Fob	remote key fob	BANK	0	10	scraper	2026-12-02 20:24:31.096
590	bank:bf6e3f034965:0:garage door opener	bf6e3f034965	Garage Door Opener	garage door opener	BANK	0	10	scraper	2026-12-02 20:24:31.096
591	bank:bf6e3f034965:0:keychain	bf6e3f034965	Keychain	keychain	BANK	0	10	scraper	2026-12-02 20:24:31.096
592	bank:bf6e3f034965:0:car remote	bf6e3f034965	Car Remote	car remote	BANK	0	10	scraper	2026-12-02 20:24:31.096
593	bank:bf6e3f034965:1:locker key	bf6e3f034965	Locker Key	locker key	BANK	1	15	scraper	2026-12-02 20:24:31.096
594	bank:bf6e3f034965:1:mailbox key	bf6e3f034965	Mailbox Key	mailbox key	BANK	1	15	scraper	2026-12-02 20:24:31.096
595	bank:bf6e3f034965:1:flat key	bf6e3f034965	Flat Key	flat key	BANK	1	15	scraper	2026-12-02 20:24:31.096
596	bank:bf6e3f034965:1:motorcycle key	bf6e3f034965	Motorcycle Key	motorcycle key	BANK	1	15	scraper	2026-12-02 20:24:31.096
597	bank:bf6e3f034965:1:key fob	bf6e3f034965	Key Fob	key fob	BANK	1	15	scraper	2026-12-02 20:24:31.096
598	bank:bf6e3f034965:1:car fob	bf6e3f034965	Car Fob	car fob	BANK	1	15	scraper	2026-12-02 20:24:31.096
599	bank:bf6e3f034965:1:garage remote	bf6e3f034965	Garage Remote	garage remote	BANK	1	15	scraper	2026-12-02 20:24:31.096
600	bank:bf6e3f034965:1:gate opener remote	bf6e3f034965	Gate Opener Remote	gate opener remote	BANK	1	15	scraper	2026-12-02 20:24:31.096
601	bank:bf6e3f034965:1:car alarm fob	bf6e3f034965	Car Alarm Fob	car alarm fob	BANK	1	15	scraper	2026-12-02 20:24:31.096
602	bank:bf6e3f034965:1:car starter remote	bf6e3f034965	Car Starter Remote	car starter remote	BANK	1	15	scraper	2026-12-02 20:24:31.096
603	bank:bf6e3f034965:2:bike lock key	bf6e3f034965	Bike Lock Key	bike lock key	BANK	2	30	scraper	2026-12-02 20:24:31.096
604	bank:bf6e3f034965:2:bicycle key	bf6e3f034965	Bicycle Key	bicycle key	BANK	2	30	scraper	2026-12-02 20:24:31.096
605	bank:bf6e3f034965:2:padlock key	bf6e3f034965	Padlock Key	padlock key	BANK	2	30	scraper	2026-12-02 20:24:31.096
606	bank:bf6e3f034965:2:hotel room key	bf6e3f034965	Hotel Room Key	hotel room key	BANK	2	30	scraper	2026-12-02 20:24:31.096
607	bank:bf6e3f034965:2:van key	bf6e3f034965	Van Key	van key	BANK	2	30	scraper	2026-12-02 20:24:31.096
608	bank:bf6e3f034965:2:scooter key	bf6e3f034965	Scooter Key	scooter key	BANK	2	30	scraper	2026-12-02 20:24:31.096
609	bank:bf6e3f034965:2:boat key	bf6e3f034965	Boat Key	boat key	BANK	2	30	scraper	2026-12-02 20:24:31.096
610	bank:bf6e3f034965:2:filing cabinet key	bf6e3f034965	Filing Cabinet Key	filing cabinet key	BANK	2	30	scraper	2026-12-02 20:24:31.096
611	bank:bf6e3f034965:2:cabinet key	bf6e3f034965	Cabinet Key	cabinet key	BANK	2	30	scraper	2026-12-02 20:24:31.096
612	bank:bf6e3f034965:2:yubikey	bf6e3f034965	YubiKey	yubikey	BANK	2	30	scraper	2026-12-02 20:24:31.096
613	bank:bf6e3f034965:3:postbox key	bf6e3f034965	Postbox Key	postbox key	BANK	3	60	scraper	2026-12-02 20:24:31.096
614	bank:bf6e3f034965:3:store key	bf6e3f034965	Store Key	store key	BANK	3	60	scraper	2026-12-02 20:24:31.096
615	bank:bf6e3f034965:3:truck key	bf6e3f034965	Truck Key	truck key	BANK	3	60	scraper	2026-12-02 20:24:31.096
617	bank:bf6e3f034965:3:trailer key	bf6e3f034965	Trailer Key	trailer key	BANK	3	60	scraper	2026-12-02 20:24:31.096
618	bank:bf6e3f034965:3:suitcase key	bf6e3f034965	Suitcase Key	suitcase key	BANK	3	60	scraper	2026-12-02 20:24:31.096
619	bank:bf6e3f034965:3:toolbox key	bf6e3f034965	Toolbox Key	toolbox key	BANK	3	60	scraper	2026-12-02 20:24:31.096
620	bank:bf6e3f034965:3:cash box key	bf6e3f034965	Cash Box Key	cash box key	BANK	3	60	scraper	2026-12-02 20:24:31.096
621	bank:bf6e3f034965:3:skeleton key	bf6e3f034965	Skeleton Key	skeleton key	BANK	3	60	scraper	2026-12-02 20:24:31.096
622	bank:bf6e3f034965:3:safe key	bf6e3f034965	Safe Key	safe key	BANK	3	60	scraper	2026-12-02 20:24:31.096
623	bank:bf6e3f034965:4:luggage key	bf6e3f034965	Luggage Key	luggage key	BANK	4	85	scraper	2026-12-02 20:24:31.096
624	bank:bf6e3f034965:4:vending machine key	bf6e3f034965	Vending Machine Key	vending machine key	BANK	4	85	scraper	2026-12-02 20:24:31.096
625	bank:bf6e3f034965:4:blank key	bf6e3f034965	Blank Key	blank key	BANK	4	85	scraper	2026-12-02 20:24:31.096
626	bank:bf6e3f034965:4:amigurumi doll	bf6e3f034965	Amigurumi Doll	amigurumi doll	BANK	4	85	scraper	2026-12-02 20:24:31.096
627	bank:bf6e3f034965:4:crochet flower	bf6e3f034965	Crochet Flower	crochet flower	BANK	4	85	scraper	2026-12-02 20:24:31.096
628	bank:bf6e3f034965:4:emergency contact tag	bf6e3f034965	Emergency Contact Tag	emergency contact tag	BANK	4	85	scraper	2026-12-02 20:24:31.096
629	bank:bf6e3f034965:4:car wash membership tag	bf6e3f034965	Car Wash Membership Tag	car wash membership tag	BANK	4	85	scraper	2026-12-02 20:24:31.096
630	bank:bf6e3f034965:4:clip light	bf6e3f034965	Clip Light	clip light	BANK	4	85	scraper	2026-12-02 20:24:31.096
631	bank:bf6e3f034965:4:glow capsule	bf6e3f034965	Glow Capsule	glow capsule	BANK	4	85	scraper	2026-12-02 20:24:31.096
632	bank:bf6e3f034965:4:emergency strobe	bf6e3f034965	Emergency Strobe	emergency strobe	BANK	4	85	scraper	2026-12-02 20:24:31.096
633	bank:bf6e3f034965:5:clock winding key	bf6e3f034965	Clock Winding Key	clock winding key	BANK	5	100	scraper	2026-12-02 20:24:31.096
634	bank:bf6e3f034965:5:fire box key	bf6e3f034965	Fire Box Key	fire box key	BANK	5	100	scraper	2026-12-02 20:24:31.096
635	bank:bf6e3f034965:5:cash capsule	bf6e3f034965	Cash Capsule	cash capsule	BANK	5	100	scraper	2026-12-02 20:24:31.096
636	bank:bf6e3f034965:5:tritium glow tag	bf6e3f034965	Tritium Glow Tag	tritium glow tag	BANK	5	100	scraper	2026-12-02 20:24:31.096
637	bank:bf6e3f034965:5:waterproof match safe	bf6e3f034965	Waterproof Match Safe	waterproof match safe	BANK	5	100	scraper	2026-12-02 20:24:31.096
638	bank:bf6e3f034965:5:golf divot tool	bf6e3f034965	Golf Divot Tool	golf divot tool	BANK	5	100	scraper	2026-12-02 20:24:31.096
639	bank:bf6e3f034965:5:fishing scale	bf6e3f034965	Fishing Scale	fishing scale	BANK	5	100	scraper	2026-12-02 20:24:31.096
640	bank:f35cae13c213:0:doorway	f35cae13c213	Doorway	doorway	BANK	0	10	scraper	2026-12-02 20:24:32.058
641	bank:f35cae13c213:0:table	f35cae13c213	Table	table	BANK	0	10	scraper	2026-12-02 20:24:32.058
642	bank:f35cae13c213:1:low ceiling	f35cae13c213	Low Ceiling	low ceiling	BANK	1	15	scraper	2026-12-02 20:24:32.058
643	bank:f35cae13c213:1:desk	f35cae13c213	Desk	desk	BANK	1	15	scraper	2026-12-02 20:24:32.058
644	bank:f35cae13c213:1:bed	f35cae13c213	Bed	bed	BANK	1	15	scraper	2026-12-02 20:24:32.058
645	bank:f35cae13c213:1:tree branch	f35cae13c213	Tree Branch	tree branch	BANK	1	15	scraper	2026-12-02 20:24:32.058
646	bank:f35cae13c213:1:clothesline	f35cae13c213	Clothesline	clothesline	BANK	1	15	scraper	2026-12-02 20:24:32.058
647	bank:f35cae13c213:1:door frame	f35cae13c213	Door Frame	door frame	BANK	1	15	scraper	2026-12-02 20:24:32.058
648	bank:f35cae13c213:1:canopy	f35cae13c213	Canopy	canopy	BANK	1	15	scraper	2026-12-02 20:24:32.058
649	bank:f35cae13c213:1:low bridge	f35cae13c213	Low Bridge	low bridge	BANK	1	15	scraper	2026-12-02 20:24:32.058
650	bank:f35cae13c213:1:monkey bars	f35cae13c213	Monkey Bars	monkey bars	BANK	1	15	scraper	2026-12-02 20:24:32.058
651	bank:f35cae13c213:1:dining table	f35cae13c213	Dining Table	dining table	BANK	1	15	scraper	2026-12-02 20:24:32.058
652	bank:f35cae13c213:2:low branch	f35cae13c213	Low Branch	low branch	BANK	2	30	scraper	2026-12-02 20:24:32.058
653	bank:f35cae13c213:2:archway	f35cae13c213	Archway	archway	BANK	2	30	scraper	2026-12-02 20:24:32.058
654	bank:f35cae13c213:2:fallen tree	f35cae13c213	Fallen Tree	fallen tree	BANK	2	30	scraper	2026-12-02 20:24:32.058
655	bank:f35cae13c213:2:spruce branches	f35cae13c213	Spruce Branches	spruce branches	BANK	2	30	scraper	2026-12-02 20:24:32.058
656	bank:f35cae13c213:2:weeping willow	f35cae13c213	Weeping Willow	weeping willow	BANK	2	30	scraper	2026-12-02 20:24:32.058
657	bank:f35cae13c213:2:garden arbor	f35cae13c213	Garden Arbor	garden arbor	BANK	2	30	scraper	2026-12-02 20:24:32.058
658	bank:f35cae13c213:2:hanging laundry	f35cae13c213	Hanging Laundry	hanging laundry	BANK	2	30	scraper	2026-12-02 20:24:32.058
659	bank:f35cae13c213:2:hanging sheet	f35cae13c213	Hanging Sheet	hanging sheet	BANK	2	30	scraper	2026-12-02 20:24:32.058
660	bank:f35cae13c213:2:clothes rack	f35cae13c213	Clothes Rack	clothes rack	BANK	2	30	scraper	2026-12-02 20:24:32.058
661	bank:f35cae13c213:2:closet rod	f35cae13c213	Closet Rod	closet rod	BANK	2	30	scraper	2026-12-02 20:24:32.058
662	bank:f35cae13c213:3:bunk bed frame	f35cae13c213	Bunk Bed Frame	bunk bed frame	BANK	3	60	scraper	2026-12-02 20:24:32.058
663	bank:f35cae13c213:3:log	f35cae13c213	Log	log	BANK	3	60	scraper	2026-12-02 20:24:32.058
664	bank:f35cae13c213:3:willow branches	f35cae13c213	Willow Branches	willow branches	BANK	3	60	scraper	2026-12-02 20:24:32.058
665	bank:f35cae13c213:3:palm frond	f35cae13c213	Palm Frond	palm frond	BANK	3	60	scraper	2026-12-02 20:24:32.058
666	bank:f35cae13c213:3:garden trellis	f35cae13c213	Garden Trellis	garden trellis	BANK	3	60	scraper	2026-12-02 20:24:32.058
667	bank:f35cae13c213:3:rose arch	f35cae13c213	Rose Arch	rose arch	BANK	3	60	scraper	2026-12-02 20:24:32.058
668	bank:f35cae13c213:3:pergola crossbeam	f35cae13c213	Pergola Crossbeam	pergola crossbeam	BANK	3	60	scraper	2026-12-02 20:24:32.058
669	bank:f35cae13c213:3:vine trellis	f35cae13c213	Vine Trellis	vine trellis	BANK	3	60	scraper	2026-12-02 20:24:32.058
670	bank:f35cae13c213:3:trellis	f35cae13c213	Trellis	trellis	BANK	3	60	scraper	2026-12-02 20:24:32.058
671	bank:f35cae13c213:3:towel	f35cae13c213	Towel	towel	BANK	3	60	scraper	2026-12-02 20:24:32.058
672	bank:f35cae13c213:4:drying rack bar	f35cae13c213	Drying Rack Bar	drying rack bar	BANK	4	85	scraper	2026-12-02 20:24:32.058
673	bank:f35cae13c213:4:duvet cover	f35cae13c213	Duvet Cover	duvet cover	BANK	4	85	scraper	2026-12-02 20:24:32.058
674	bank:f35cae13c213:4:shelf bracket	f35cae13c213	Shelf Bracket	shelf bracket	BANK	4	85	scraper	2026-12-02 20:24:32.058
675	bank:f35cae13c213:4:floor joist	f35cae13c213	Floor Joist	floor joist	BANK	4	85	scraper	2026-12-02 20:24:32.058
676	bank:f35cae13c213:4:screen door frame	f35cae13c213	Screen Door Frame	screen door frame	BANK	4	85	scraper	2026-12-02 20:24:32.058
677	bank:f35cae13c213:4:cafe menu sign	f35cae13c213	Café Menu Sign	cafe menu sign	BANK	4	85	scraper	2026-12-02 20:24:32.058
678	bank:f35cae13c213:4:roof rack crossbar	f35cae13c213	Roof Rack Crossbar	roof rack crossbar	BANK	4	85	scraper	2026-12-02 20:24:32.058
679	bank:f35cae13c213:4:dock crossbeam	f35cae13c213	Dock Crossbeam	dock crossbeam	BANK	4	85	scraper	2026-12-02 20:24:32.058
680	bank:f35cae13c213:4:deck joist	f35cae13c213	Deck Joist	deck joist	BANK	4	85	scraper	2026-12-02 20:24:32.058
681	bank:f35cae13c213:4:boat cover	f35cae13c213	Boat Cover	boat cover	BANK	4	85	scraper	2026-12-02 20:24:32.058
682	bank:f35cae13c213:5:hobbit door	f35cae13c213	Hobbit Door	hobbit door	BANK	5	100	scraper	2026-12-02 20:24:32.058
683	bank:f35cae13c213:5:photography boom arm	f35cae13c213	Photography Boom Arm	photography boom arm	BANK	5	100	scraper	2026-12-02 20:24:32.058
684	bank:f35cae13c213:5:scaffold cross brace	f35cae13c213	Scaffold Cross Brace	scaffold cross brace	BANK	5	100	scraper	2026-12-02 20:24:32.058
685	bank:f35cae13c213:5:arched culvert	f35cae13c213	Arched Culvert	arched culvert	BANK	5	100	scraper	2026-12-02 20:24:32.058
686	bank:f35cae13c213:5:bimini top	f35cae13c213	Bimini Top	bimini top	BANK	5	100	scraper	2026-12-02 20:24:32.058
687	bank:f35cae13c213:5:spinnaker pole	f35cae13c213	Spinnaker Pole	spinnaker pole	BANK	5	100	scraper	2026-12-02 20:24:32.058
688	bank:f35cae13c213:5:windsurfing boom	f35cae13c213	Windsurfing Boom	windsurfing boom	BANK	5	100	scraper	2026-12-02 20:24:32.058
689	bank:f35cae13c213:5:queue stanchion belt	f35cae13c213	Queue Stanchion Belt	queue stanchion belt	BANK	5	100	scraper	2026-12-02 20:24:32.058
690	bank:f35cae13c213:5:camera jib arm	f35cae13c213	Camera Jib Arm	camera jib arm	BANK	5	100	scraper	2026-12-02 20:24:32.058
691	bank:18kk8m11cxxm:0:gecko	18kk8m11cxxm	Gecko	gecko	BANK	0	10	scraper	2026-12-02 20:24:32.903
692	bank:18kk8m11cxxm:0:iguana	18kk8m11cxxm	Iguana	iguana	BANK	0	10	scraper	2026-12-02 20:24:32.903
693	bank:18kk8m11cxxm:0:chameleon	18kk8m11cxxm	Chameleon	chameleon	BANK	0	10	scraper	2026-12-02 20:24:32.903
694	bank:18kk8m11cxxm:0:anole	18kk8m11cxxm	Anole	anole	BANK	0	10	scraper	2026-12-02 20:24:32.903
695	bank:18kk8m11cxxm:0:skink	18kk8m11cxxm	Skink	skink	BANK	0	10	scraper	2026-12-02 20:24:32.903
696	bank:18kk8m11cxxm:1:monitor lizard	18kk8m11cxxm	Monitor Lizard	monitor lizard	BANK	1	15	scraper	2026-12-02 20:24:32.903
697	bank:18kk8m11cxxm:1:gila monster	18kk8m11cxxm	Gila Monster	gila monster	BANK	1	15	scraper	2026-12-02 20:24:32.903
698	bank:18kk8m11cxxm:1:basilisk	18kk8m11cxxm	Basilisk	basilisk	BANK	1	15	scraper	2026-12-02 20:24:32.903
699	bank:18kk8m11cxxm:1:uromastyx	18kk8m11cxxm	Uromastyx	uromastyx	BANK	1	15	scraper	2026-12-02 20:24:32.903
700	bank:18kk8m11cxxm:1:frilled lizard	18kk8m11cxxm	Frilled Lizard	frilled lizard	BANK	1	15	scraper	2026-12-02 20:24:32.903
701	bank:18kk8m11cxxm:1:horned lizard	18kk8m11cxxm	Horned Lizard	horned lizard	BANK	1	15	scraper	2026-12-02 20:24:32.903
702	bank:18kk8m11cxxm:1:blue tongued skink	18kk8m11cxxm	Blue-Tongued Skink	blue tongued skink	BANK	1	15	scraper	2026-12-02 20:24:32.903
703	bank:18kk8m11cxxm:1:glass lizard	18kk8m11cxxm	Glass Lizard	glass lizard	BANK	1	15	scraper	2026-12-02 20:24:32.903
704	bank:18kk8m11cxxm:1:alligator lizard	18kk8m11cxxm	Alligator Lizard	alligator lizard	BANK	1	15	scraper	2026-12-02 20:24:32.903
705	bank:18kk8m11cxxm:1:agama	18kk8m11cxxm	Agama	agama	BANK	1	15	scraper	2026-12-02 20:24:32.903
706	bank:18kk8m11cxxm:2:bearded dragon	18kk8m11cxxm	Bearded Dragon	bearded dragon	BANK	2	30	scraper	2026-12-02 20:24:32.903
707	bank:18kk8m11cxxm:2:green iguana	18kk8m11cxxm	Green Iguana	green iguana	BANK	2	30	scraper	2026-12-02 20:24:32.903
708	bank:18kk8m11cxxm:2:leopard gecko	18kk8m11cxxm	Leopard Gecko	leopard gecko	BANK	2	30	scraper	2026-12-02 20:24:32.903
709	bank:18kk8m11cxxm:2:crested gecko	18kk8m11cxxm	Crested Gecko	crested gecko	BANK	2	30	scraper	2026-12-02 20:24:32.903
710	bank:18kk8m11cxxm:2:tokay gecko	18kk8m11cxxm	Tokay Gecko	tokay gecko	BANK	2	30	scraper	2026-12-02 20:24:32.903
711	bank:18kk8m11cxxm:2:desert iguana	18kk8m11cxxm	Desert Iguana	desert iguana	BANK	2	30	scraper	2026-12-02 20:24:32.903
712	bank:18kk8m11cxxm:2:jacksons chameleon	18kk8m11cxxm	Jackson's Chameleon	jacksons chameleon	BANK	2	30	scraper	2026-12-02 20:24:32.903
713	bank:18kk8m11cxxm:2:veiled chameleon	18kk8m11cxxm	Veiled Chameleon	veiled chameleon	BANK	2	30	scraper	2026-12-02 20:24:32.903
714	bank:18kk8m11cxxm:2:savannah monitor	18kk8m11cxxm	Savannah Monitor	savannah monitor	BANK	2	30	scraper	2026-12-02 20:24:32.903
715	bank:18kk8m11cxxm:2:nile monitor	18kk8m11cxxm	Nile Monitor	nile monitor	BANK	2	30	scraper	2026-12-02 20:24:32.903
716	bank:18kk8m11cxxm:3:green basilisk	18kk8m11cxxm	Green Basilisk	green basilisk	BANK	3	60	scraper	2026-12-02 20:24:32.903
717	bank:18kk8m11cxxm:3:brown basilisk	18kk8m11cxxm	Brown Basilisk	brown basilisk	BANK	3	60	scraper	2026-12-02 20:24:32.903
718	bank:18kk8m11cxxm:3:crocodile skink	18kk8m11cxxm	Crocodile Skink	crocodile skink	BANK	3	60	scraper	2026-12-02 20:24:32.903
719	bank:18kk8m11cxxm:3:king snake skink	18kk8m11cxxm	King Snake Skink	king snake skink	BANK	3	60	scraper	2026-12-02 20:24:32.903
720	bank:18kk8m11cxxm:3:northern alligator lizard	18kk8m11cxxm	Northern Alligator Lizard	northern alligator lizard	BANK	3	60	scraper	2026-12-02 20:24:32.903
721	bank:18kk8m11cxxm:3:southern alligator lizard	18kk8m11cxxm	Southern Alligator Lizard	southern alligator lizard	BANK	3	60	scraper	2026-12-02 20:24:32.903
722	bank:18kk8m11cxxm:3:western fence lizard	18kk8m11cxxm	Western Fence Lizard	western fence lizard	BANK	3	60	scraper	2026-12-02 20:24:32.903
723	bank:18kk8m11cxxm:3:eastern fence lizard	18kk8m11cxxm	Eastern Fence Lizard	eastern fence lizard	BANK	3	60	scraper	2026-12-02 20:24:32.903
724	bank:18kk8m11cxxm:3:round tailed horned lizard	18kk8m11cxxm	Round-Tailed Horned Lizard	round tailed horned lizard	BANK	3	60	scraper	2026-12-02 20:24:32.903
725	bank:18kk8m11cxxm:3:desert horned lizard	18kk8m11cxxm	Desert Horned Lizard	desert horned lizard	BANK	3	60	scraper	2026-12-02 20:24:32.903
726	bank:18kk8m11cxxm:4:yucatan spiny tailed iguana	18kk8m11cxxm	Yucatan Spiny-Tailed Iguana	yucatan spiny tailed iguana	BANK	4	85	scraper	2026-12-02 20:24:32.903
727	bank:18kk8m11cxxm:4:black spiny tailed iguana	18kk8m11cxxm	Black Spiny-Tailed Iguana	black spiny tailed iguana	BANK	4	85	scraper	2026-12-02 20:24:32.903
728	bank:18kk8m11cxxm:4:grand cayman blue iguana	18kk8m11cxxm	Grand Cayman Blue Iguana	grand cayman blue iguana	BANK	4	85	scraper	2026-12-02 20:24:32.903
729	bank:18kk8m11cxxm:4:fiji crested iguana	18kk8m11cxxm	Fiji Crested Iguana	fiji crested iguana	BANK	4	85	scraper	2026-12-02 20:24:32.903
730	bank:18kk8m11cxxm:4:anegada ground iguana	18kk8m11cxxm	Anegada Ground Iguana	anegada ground iguana	BANK	4	85	scraper	2026-12-02 20:24:32.903
731	bank:18kk8m11cxxm:4:lesser antillean iguana	18kk8m11cxxm	Lesser Antillean Iguana	lesser antillean iguana	BANK	4	85	scraper	2026-12-02 20:24:32.903
732	bank:18kk8m11cxxm:4:brachylophus	18kk8m11cxxm	Brachylophus	brachylophus	BANK	4	85	scraper	2026-12-02 20:24:32.903
733	bank:18kk8m11cxxm:4:dipsosaurus	18kk8m11cxxm	Dipsosaurus	dipsosaurus	BANK	4	85	scraper	2026-12-02 20:24:32.903
734	bank:18kk8m11cxxm:4:uma	18kk8m11cxxm	Uma	uma	BANK	4	85	scraper	2026-12-02 20:24:32.903
735	bank:18kk8m11cxxm:4:xantusia	18kk8m11cxxm	Xantusia	xantusia	BANK	4	85	scraper	2026-12-02 20:24:32.903
736	bank:18kk8m11cxxm:5:pygopus	18kk8m11cxxm	Pygopus	pygopus	BANK	5	100	scraper	2026-12-02 20:24:32.903
737	bank:18kk8m11cxxm:5:aprasia	18kk8m11cxxm	Aprasia	aprasia	BANK	5	100	scraper	2026-12-02 20:24:32.903
738	bank:18kk8m11cxxm:5:lialis burtonis	18kk8m11cxxm	Lialis Burtonis	lialis burtonis	BANK	5	100	scraper	2026-12-02 20:24:32.903
739	bank:18kk8m11cxxm:5:anniella	18kk8m11cxxm	Anniella	anniella	BANK	5	100	scraper	2026-12-02 20:24:32.903
740	bank:18kk8m11cxxm:5:lanthanotus	18kk8m11cxxm	Lanthanotus	lanthanotus	BANK	5	100	scraper	2026-12-02 20:24:32.903
741	bank:18kk8m11cxxm:5:beverlys skink	18kk8m11cxxm	Beverly's Skink	beverlys skink	BANK	5	100	scraper	2026-12-02 20:24:32.903
742	bank:18kk8m11cxxm:5:sierra juarez worm lizard	18kk8m11cxxm	Sierra Juarez Worm Lizard	sierra juarez worm lizard	BANK	5	100	scraper	2026-12-02 20:24:32.903
743	bank:18kk8m11cxxm:5:cuban night lizard	18kk8m11cxxm	Cuban Night Lizard	cuban night lizard	BANK	5	100	scraper	2026-12-02 20:24:32.903
744	bank:18kk8m11cxxm:5:smaug giganteus	18kk8m11cxxm	Smaug Giganteus	smaug giganteus	BANK	5	100	scraper	2026-12-02 20:24:32.903
745	bank:18kk8m11cxxm:5:pygmy blue tongue	18kk8m11cxxm	Pygmy blue-tongue	pygmy blue tongue	BANK	5	100	scraper	2026-12-02 20:24:32.903
746	bank:pw52tf1fta59:0:car	pw52tf1fta59	Car	car	BANK	0	10	scraper	2026-12-02 20:25:41.302
747	bank:pw52tf1fta59:0:bus	pw52tf1fta59	Bus	bus	BANK	0	10	scraper	2026-12-02 20:25:41.302
748	bank:pw52tf1fta59:0:train	pw52tf1fta59	Train	train	BANK	0	10	scraper	2026-12-02 20:25:41.302
749	bank:pw52tf1fta59:0:plane	pw52tf1fta59	Plane	plane	BANK	0	10	scraper	2026-12-02 20:25:41.302
750	bank:pw52tf1fta59:0:bicycle	pw52tf1fta59	Bicycle	bicycle	BANK	0	10	scraper	2026-12-02 20:25:41.302
751	bank:pw52tf1fta59:0:electric car	pw52tf1fta59	Electric car	electric car	BANK	0	10	scraper	2026-12-02 20:25:41.302
752	bank:pw52tf1fta59:0:jeep	pw52tf1fta59	Jeep	jeep	BANK	0	10	scraper	2026-12-02 20:25:41.302
753	bank:pw52tf1fta59:0:mountain bike	pw52tf1fta59	Mountain bike	mountain bike	BANK	0	10	scraper	2026-12-02 20:25:41.302
754	bank:pw52tf1fta59:0:police car	pw52tf1fta59	Police car	police car	BANK	0	10	scraper	2026-12-02 20:25:41.302
755	bank:pw52tf1fta59:0:sailboat	pw52tf1fta59	Sailboat	sailboat	BANK	0	10	scraper	2026-12-02 20:25:41.302
756	bank:pw52tf1fta59:1:truck	pw52tf1fta59	Truck	truck	BANK	1	15	scraper	2026-12-02 20:25:41.302
757	bank:pw52tf1fta59:1:boat	pw52tf1fta59	Boat	boat	BANK	1	15	scraper	2026-12-02 20:25:41.302
758	bank:pw52tf1fta59:1:taxi	pw52tf1fta59	Taxi	taxi	BANK	1	15	scraper	2026-12-02 20:25:41.302
759	bank:pw52tf1fta59:1:motorcycle	pw52tf1fta59	Motorcycle	motorcycle	BANK	1	15	scraper	2026-12-02 20:25:41.302
760	bank:pw52tf1fta59:1:subway	pw52tf1fta59	Subway	subway	BANK	1	15	scraper	2026-12-02 20:25:41.302
761	bank:pw52tf1fta59:1:scooter	pw52tf1fta59	Scooter	scooter	BANK	1	15	scraper	2026-12-02 20:25:41.302
762	bank:pw52tf1fta59:1:ship	pw52tf1fta59	Ship	ship	BANK	1	15	scraper	2026-12-02 20:25:41.302
763	bank:pw52tf1fta59:1:tram	pw52tf1fta59	Tram	tram	BANK	1	15	scraper	2026-12-02 20:25:41.302
764	bank:pw52tf1fta59:1:helicopter	pw52tf1fta59	Helicopter	helicopter	BANK	1	15	scraper	2026-12-02 20:25:41.302
765	bank:pw52tf1fta59:1:van	pw52tf1fta59	Van	van	BANK	1	15	scraper	2026-12-02 20:25:41.302
766	bank:pw52tf1fta59:2:ferry	pw52tf1fta59	Ferry	ferry	BANK	2	30	scraper	2026-12-02 20:25:41.302
767	bank:pw52tf1fta59:2:skateboard	pw52tf1fta59	Skateboard	skateboard	BANK	2	30	scraper	2026-12-02 20:25:41.302
768	bank:pw52tf1fta59:2:cable car	pw52tf1fta59	Cable Car	cable car	BANK	2	30	scraper	2026-12-02 20:25:41.302
769	bank:pw52tf1fta59:2:horse	pw52tf1fta59	Horse	horse	BANK	2	30	scraper	2026-12-02 20:25:41.302
770	bank:pw52tf1fta59:2:canoe	pw52tf1fta59	Canoe	canoe	BANK	2	30	scraper	2026-12-02 20:25:41.302
771	bank:pw52tf1fta59:2:kayak	pw52tf1fta59	Kayak	kayak	BANK	2	30	scraper	2026-12-02 20:25:41.302
772	bank:pw52tf1fta59:2:limousine	pw52tf1fta59	Limousine	limousine	BANK	2	30	scraper	2026-12-02 20:25:41.302
773	bank:pw52tf1fta59:2:rickshaw	pw52tf1fta59	Rickshaw	rickshaw	BANK	2	30	scraper	2026-12-02 20:25:41.302
774	bank:pw52tf1fta59:2:segway	pw52tf1fta59	Segway	segway	BANK	2	30	scraper	2026-12-02 20:25:41.302
775	bank:pw52tf1fta59:2:moped	pw52tf1fta59	Moped	moped	BANK	2	30	scraper	2026-12-02 20:25:41.302
776	bank:pw52tf1fta59:3:funicular	pw52tf1fta59	Funicular	funicular	BANK	3	60	scraper	2026-12-02 20:25:41.302
777	bank:pw52tf1fta59:3:tuk tuk	pw52tf1fta59	Tuk Tuk	tuk tuk	BANK	3	60	scraper	2026-12-02 20:25:41.302
778	bank:pw52tf1fta59:3:gondola lift	pw52tf1fta59	Gondola Lift	gondola lift	BANK	3	60	scraper	2026-12-02 20:25:41.302
779	bank:pw52tf1fta59:3:trolleybus	pw52tf1fta59	Trolleybus	trolleybus	BANK	3	60	scraper	2026-12-02 20:25:41.302
780	bank:pw52tf1fta59:3:cable railway	pw52tf1fta59	Cable Railway	cable railway	BANK	3	60	scraper	2026-12-02 20:25:41.302
781	bank:pw52tf1fta59:3:seaplane	pw52tf1fta59	Seaplane	seaplane	BANK	3	60	scraper	2026-12-02 20:25:41.302
782	bank:pw52tf1fta59:3:barge	pw52tf1fta59	Barge	barge	BANK	3	60	scraper	2026-12-02 20:25:41.302
783	bank:pw52tf1fta59:3:dhow	pw52tf1fta59	Dhow	dhow	BANK	3	60	scraper	2026-12-02 20:25:41.302
784	bank:pw52tf1fta59:3:sampan	pw52tf1fta59	Sampan	sampan	BANK	3	60	scraper	2026-12-02 20:25:41.302
785	bank:pw52tf1fta59:3:jitney	pw52tf1fta59	Jitney	jitney	BANK	3	60	scraper	2026-12-02 20:25:41.302
786	bank:pw52tf1fta59:4:horsecar	pw52tf1fta59	Horsecar	horsecar	BANK	4	85	scraper	2026-12-02 20:25:41.302
787	bank:pw52tf1fta59:4:ricksha	pw52tf1fta59	Ricksha	ricksha	BANK	4	85	scraper	2026-12-02 20:25:41.302
788	bank:pw52tf1fta59:4:bicitaxi	pw52tf1fta59	Bicitaxi	bicitaxi	BANK	4	85	scraper	2026-12-02 20:25:41.302
789	bank:pw52tf1fta59:4:palanquin	pw52tf1fta59	Palanquin	palanquin	BANK	4	85	scraper	2026-12-02 20:25:41.302
790	bank:pw52tf1fta59:4:sedan chair	pw52tf1fta59	Sedan Chair	sedan chair	BANK	4	85	scraper	2026-12-02 20:25:41.302
791	bank:pw52tf1fta59:4:coracle	pw52tf1fta59	Coracle	coracle	BANK	4	85	scraper	2026-12-02 20:25:41.302
792	bank:pw52tf1fta59:4:dinghy	pw52tf1fta59	Dinghy	dinghy	BANK	4	85	scraper	2026-12-02 20:25:41.302
793	bank:pw52tf1fta59:4:whaleboat	pw52tf1fta59	Whaleboat	whaleboat	BANK	4	85	scraper	2026-12-02 20:25:41.302
794	bank:pw52tf1fta59:4:schooner	pw52tf1fta59	Schooner	schooner	BANK	4	85	scraper	2026-12-02 20:25:41.302
795	bank:pw52tf1fta59:4:ketch	pw52tf1fta59	Ketch	ketch	BANK	4	85	scraper	2026-12-02 20:25:41.302
796	bank:pw52tf1fta59:5:hansom cab	pw52tf1fta59	Hansom Cab	hansom cab	BANK	5	100	scraper	2026-12-02 20:25:41.302
797	bank:pw52tf1fta59:5:land yacht	pw52tf1fta59	Land Yacht	land yacht	BANK	5	100	scraper	2026-12-02 20:25:41.302
798	bank:pw52tf1fta59:5:skycycle	pw52tf1fta59	Skycycle	skycycle	BANK	5	100	scraper	2026-12-02 20:25:41.302
799	bank:pw52tf1fta59:5:travois	pw52tf1fta59	Travois	travois	BANK	5	100	scraper	2026-12-02 20:25:41.302
800	bank:pw52tf1fta59:5:vaporetto	pw52tf1fta59	Vaporetto	vaporetto	BANK	5	100	scraper	2026-12-02 20:25:41.302
801	bank:pw52tf1fta59:5:ropeway	pw52tf1fta59	Ropeway	ropeway	BANK	5	100	scraper	2026-12-02 20:25:41.302
802	bank:pw52tf1fta59:5:ski tow	pw52tf1fta59	Ski Tow	ski tow	BANK	5	100	scraper	2026-12-02 20:25:41.302
803	bank:pw52tf1fta59:5:horsebus	pw52tf1fta59	Horsebus	horsebus	BANK	5	100	scraper	2026-12-02 20:25:41.302
804	bank:pw52tf1fta59:5:manpowered aircraft	pw52tf1fta59	Manpowered Aircraft	manpowered aircraft	BANK	5	100	scraper	2026-12-02 20:25:41.302
805	bank:pw52tf1fta59:5:charabanc	pw52tf1fta59	Charabanc	charabanc	BANK	5	100	scraper	2026-12-02 20:25:41.302
806	bank:1ll42k919tza:0:dragon	1ll42k919tza	Dragon	dragon	BANK	0	10	scraper	2026-12-02 20:25:42.046
807	bank:1ll42k919tza:0:pegasus	1ll42k919tza	Pegasus	pegasus	BANK	0	10	scraper	2026-12-02 20:25:42.046
808	bank:1ll42k919tza:0:phoenix	1ll42k919tza	Phoenix	phoenix	BANK	0	10	scraper	2026-12-02 20:25:42.046
809	bank:1ll42k919tza:0:griffin	1ll42k919tza	Griffin	griffin	BANK	0	10	scraper	2026-12-02 20:25:42.046
810	bank:1ll42k919tza:0:fairy	1ll42k919tza	Fairy	fairy	BANK	0	10	scraper	2026-12-02 20:25:42.046
811	bank:1ll42k919tza:0:angel	1ll42k919tza	Angel	angel	BANK	0	10	scraper	2026-12-02 20:25:42.046
812	bank:1ll42k919tza:0:harpy	1ll42k919tza	Harpy	harpy	BANK	0	10	scraper	2026-12-02 20:25:42.046
813	bank:1ll42k919tza:0:sphinx	1ll42k919tza	Sphinx	sphinx	BANK	0	10	scraper	2026-12-02 20:25:42.046
814	bank:1ll42k919tza:1:wyvern	1ll42k919tza	Wyvern	wyvern	BANK	1	15	scraper	2026-12-02 20:25:42.046
815	bank:1ll42k919tza:1:hippogriff	1ll42k919tza	Hippogriff	hippogriff	BANK	1	15	scraper	2026-12-02 20:25:42.046
816	bank:1ll42k919tza:1:cupid	1ll42k919tza	Cupid	cupid	BANK	1	15	scraper	2026-12-02 20:25:42.046
817	bank:1ll42k919tza:1:thunderbird	1ll42k919tza	Thunderbird	thunderbird	BANK	1	15	scraper	2026-12-02 20:25:42.046
818	bank:1ll42k919tza:1:roc	1ll42k919tza	Roc	roc	BANK	1	15	scraper	2026-12-02 20:25:42.046
819	bank:1ll42k919tza:1:gargoyle	1ll42k919tza	Gargoyle	gargoyle	BANK	1	15	scraper	2026-12-02 20:25:42.046
820	bank:1ll42k919tza:2:siren	1ll42k919tza	Siren	siren	BANK	2	30	scraper	2026-12-02 20:25:42.046
821	bank:1ll42k919tza:2:valkyrie	1ll42k919tza	Valkyrie	valkyrie	BANK	2	30	scraper	2026-12-02 20:25:42.046
822	bank:1ll42k919tza:2:cockatrice	1ll42k919tza	Cockatrice	cockatrice	BANK	2	30	scraper	2026-12-02 20:25:42.046
823	bank:1ll42k919tza:2:pixie	1ll42k919tza	Pixie	pixie	BANK	2	30	scraper	2026-12-02 20:25:42.046
824	bank:1ll42k919tza:2:sprite	1ll42k919tza	Sprite	sprite	BANK	2	30	scraper	2026-12-02 20:25:42.046
825	bank:1ll42k919tza:2:cherub	1ll42k919tza	Cherub	cherub	BANK	2	30	scraper	2026-12-02 20:25:42.046
826	bank:1ll42k919tza:2:seraph	1ll42k919tza	Seraph	seraph	BANK	2	30	scraper	2026-12-02 20:25:42.046
827	bank:1ll42k919tza:2:garuda	1ll42k919tza	Garuda	garuda	BANK	2	30	scraper	2026-12-02 20:25:42.046
828	bank:1ll42k919tza:2:quetzalcoatl	1ll42k919tza	Quetzalcoatl	quetzalcoatl	BANK	2	30	scraper	2026-12-02 20:25:42.046
829	bank:1ll42k919tza:2:alicorn	1ll42k919tza	Alicorn	alicorn	BANK	2	30	scraper	2026-12-02 20:25:42.046
830	bank:1ll42k919tza:3:fenghuang	1ll42k919tza	Fenghuang	fenghuang	BANK	3	60	scraper	2026-12-02 20:25:42.046
831	bank:1ll42k919tza:3:lamassu	1ll42k919tza	Lamassu	lamassu	BANK	3	60	scraper	2026-12-02 20:25:42.046
832	bank:1ll42k919tza:3:anzu	1ll42k919tza	Anzu	anzu	BANK	3	60	scraper	2026-12-02 20:25:42.046
833	bank:1ll42k919tza:3:ziz	1ll42k919tza	Ziz	ziz	BANK	3	60	scraper	2026-12-02 20:25:42.046
834	bank:1ll42k919tza:3:bennu	1ll42k919tza	Bennu	bennu	BANK	3	60	scraper	2026-12-02 20:25:42.046
835	bank:1ll42k919tza:3:huma bird	1ll42k919tza	Huma bird	huma bird	BANK	3	60	scraper	2026-12-02 20:25:42.046
836	bank:1ll42k919tza:3:manticore	1ll42k919tza	Manticore	manticore	BANK	3	60	scraper	2026-12-02 20:25:42.046
837	bank:1ll42k919tza:3:peryton	1ll42k919tza	Peryton	peryton	BANK	3	60	scraper	2026-12-02 20:25:42.046
838	bank:1ll42k919tza:3:amphiptere	1ll42k919tza	Amphiptere	amphiptere	BANK	3	60	scraper	2026-12-02 20:25:42.046
839	bank:1ll42k919tza:3:stymphalian bird	1ll42k919tza	Stymphalian bird	stymphalian bird	BANK	3	60	scraper	2026-12-02 20:25:42.046
840	bank:1ll42k919tza:4:peri	1ll42k919tza	Peri	peri	BANK	4	85	scraper	2026-12-02 20:25:42.046
841	bank:1ll42k919tza:4:alkonost	1ll42k919tza	Alkonost	alkonost	BANK	4	85	scraper	2026-12-02 20:25:42.046
842	bank:1ll42k919tza:4:sirin	1ll42k919tza	Sirin	sirin	BANK	4	85	scraper	2026-12-02 20:25:42.046
843	bank:1ll42k919tza:4:gamayun	1ll42k919tza	Gamayun	gamayun	BANK	4	85	scraper	2026-12-02 20:25:42.046
844	bank:1ll42k919tza:4:pixiu	1ll42k919tza	Pixiu	pixiu	BANK	4	85	scraper	2026-12-02 20:25:42.046
845	bank:1ll42k919tza:4:piasa	1ll42k919tza	Piasa	piasa	BANK	4	85	scraper	2026-12-02 20:25:42.046
846	bank:1ll42k919tza:4:camazotz	1ll42k919tza	Camazotz	camazotz	BANK	4	85	scraper	2026-12-02 20:25:42.046
847	bank:1ll42k919tza:4:ahool	1ll42k919tza	Ahool	ahool	BANK	4	85	scraper	2026-12-02 20:25:42.046
848	bank:1ll42k919tza:4:caladrius	1ll42k919tza	Caladrius	caladrius	BANK	4	85	scraper	2026-12-02 20:25:42.046
849	bank:1ll42k919tza:4:vishap	1ll42k919tza	Vishap	vishap	BANK	4	85	scraper	2026-12-02 20:25:42.046
850	bank:1ll42k919tza:5:batsquatch	1ll42k919tza	Batsquatch	batsquatch	BANK	5	100	scraper	2026-12-02 20:25:42.046
851	bank:1ll42k919tza:5:itsumade	1ll42k919tza	Itsumade	itsumade	BANK	5	100	scraper	2026-12-02 20:25:42.046
852	bank:1ll42k919tza:5:bar juchne	1ll42k919tza	Bar Juchne	bar juchne	BANK	5	100	scraper	2026-12-02 20:25:42.046
853	bank:1ll42k919tza:5:hakawai	1ll42k919tza	Hakawai	hakawai	BANK	5	100	scraper	2026-12-02 20:25:42.046
854	bank:1ll42k919tza:5:kongamato	1ll42k919tza	Kongamato	kongamato	BANK	5	100	scraper	2026-12-02 20:25:42.046
855	bank:1ll42k919tza:5:olitiau	1ll42k919tza	Olitiau	olitiau	BANK	5	100	scraper	2026-12-02 20:25:42.046
856	bank:1ll42k919tza:5:jingwei	1ll42k919tza	Jingwei	jingwei	BANK	5	100	scraper	2026-12-02 20:25:42.046
857	bank:1ll42k919tza:5:feilian	1ll42k919tza	Feilian	feilian	BANK	5	100	scraper	2026-12-02 20:25:42.046
858	bank:1ll42k919tza:5:minokawa	1ll42k919tza	Minokawa	minokawa	BANK	5	100	scraper	2026-12-02 20:25:42.046
859	bank:1ll42k919tza:5:sarimanok	1ll42k919tza	Sarimanok	sarimanok	BANK	5	100	scraper	2026-12-02 20:25:42.046
860	bank:nk079zlaz20m:0:badminton	nk079zlaz20m	Badminton	badminton	BANK	0	10	scraper	2026-12-02 20:25:42.96
861	bank:nk079zlaz20m:0:cross country running	nk079zlaz20m	Cross-Country Running	cross country running	BANK	0	10	scraper	2026-12-02 20:25:42.96
862	bank:nk079zlaz20m:0:golf	nk079zlaz20m	Golf	golf	BANK	0	10	scraper	2026-12-02 20:25:42.96
863	bank:nk079zlaz20m:0:running	nk079zlaz20m	Running	running	BANK	0	10	scraper	2026-12-02 20:25:42.96
864	bank:nk079zlaz20m:0:swimming	nk079zlaz20m	Swimming	swimming	BANK	0	10	scraper	2026-12-02 20:25:42.96
865	bank:nk079zlaz20m:0:tennis	nk079zlaz20m	Tennis	tennis	BANK	0	10	scraper	2026-12-02 20:25:42.96
866	bank:nk079zlaz20m:0:mixed martial arts	nk079zlaz20m	Mixed Martial Arts	mixed martial arts	BANK	0	10	scraper	2026-12-02 20:25:42.96
867	bank:nk079zlaz20m:1:5k run	nk079zlaz20m	5K Run	5k run	BANK	1	15	scraper	2026-12-02 20:25:42.96
868	bank:nk079zlaz20m:1:archery	nk079zlaz20m	Archery	archery	BANK	1	15	scraper	2026-12-02 20:25:42.96
869	bank:nk079zlaz20m:1:bouldering	nk079zlaz20m	Bouldering	bouldering	BANK	1	15	scraper	2026-12-02 20:25:42.96
870	bank:nk079zlaz20m:1:bowling	nk079zlaz20m	Bowling	bowling	BANK	1	15	scraper	2026-12-02 20:25:42.96
871	bank:nk079zlaz20m:1:boxing	nk079zlaz20m	Boxing	boxing	BANK	1	15	scraper	2026-12-02 20:25:42.96
872	bank:nk079zlaz20m:1:chess	nk079zlaz20m	Chess	chess	BANK	1	15	scraper	2026-12-02 20:25:42.96
873	bank:nk079zlaz20m:1:cycling	nk079zlaz20m	Cycling	cycling	BANK	1	15	scraper	2026-12-02 20:25:42.96
874	bank:nk079zlaz20m:1:diving	nk079zlaz20m	Diving	diving	BANK	1	15	scraper	2026-12-02 20:25:42.96
875	bank:nk079zlaz20m:1:figure skating	nk079zlaz20m	Figure Skating	figure skating	BANK	1	15	scraper	2026-12-02 20:25:42.96
876	bank:nk079zlaz20m:1:gymnastics	nk079zlaz20m	Gymnastics	gymnastics	BANK	1	15	scraper	2026-12-02 20:25:42.96
877	bank:nk079zlaz20m:2:disc golf	nk079zlaz20m	Disc Golf	disc golf	BANK	2	30	scraper	2026-12-02 20:25:42.96
878	bank:nk079zlaz20m:2:lawn bowls	nk079zlaz20m	Lawn Bowls	lawn bowls	BANK	2	30	scraper	2026-12-02 20:25:42.96
879	bank:nk079zlaz20m:2:show jumping	nk079zlaz20m	Show Jumping	show jumping	BANK	2	30	scraper	2026-12-02 20:25:42.96
880	bank:nk079zlaz20m:2:shot put	nk079zlaz20m	Shot Put	shot put	BANK	2	30	scraper	2026-12-02 20:25:42.96
881	bank:nk079zlaz20m:2:javelin throw	nk079zlaz20m	Javelin Throw	javelin throw	BANK	2	30	scraper	2026-12-02 20:25:42.96
882	bank:nk079zlaz20m:2:bowls	nk079zlaz20m	Bowls	bowls	BANK	2	30	scraper	2026-12-02 20:25:42.96
883	bank:nk079zlaz20m:3:skeleton	nk079zlaz20m	Skeleton	skeleton	BANK	3	60	scraper	2026-12-02 20:25:42.96
884	bank:nk079zlaz20m:3:submission wrestling	nk079zlaz20m	Submission Wrestling	submission wrestling	BANK	3	60	scraper	2026-12-02 20:25:42.96
885	bank:nk079zlaz20m:3:jai alai	nk079zlaz20m	Jai alai	jai alai	BANK	3	60	scraper	2026-12-02 20:25:42.96
886	bank:nk079zlaz20m:4:bar billiards	nk079zlaz20m	Bar Billiards	bar billiards	BANK	4	85	scraper	2026-12-02 20:25:42.96
887	bank:nk079zlaz20m:5:fitasc sporting	nk079zlaz20m	FITASC Sporting	fitasc sporting	BANK	5	100	scraper	2026-12-02 20:25:42.96
888	bank:nk079zlaz20m:5:goat tying	nk079zlaz20m	Goat Tying	goat tying	BANK	5	100	scraper	2026-12-02 20:25:42.96
889	bank:nk079zlaz20m:5:jam skating	nk079zlaz20m	Jam Skating	jam skating	BANK	5	100	scraper	2026-12-02 20:25:42.96
890	bank:nk079zlaz20m:5:mountain bike orienteering	nk079zlaz20m	Mountain Bike Orienteering	mountain bike orienteering	BANK	5	100	scraper	2026-12-02 20:25:42.96
891	bank:nk079zlaz20m:5:pedestrianism	nk079zlaz20m	Pedestrianism	pedestrianism	BANK	5	100	scraper	2026-12-02 20:25:42.96
892	bank:nk079zlaz20m:5:radio orienteering	nk079zlaz20m	Radio Orienteering	radio orienteering	BANK	5	100	scraper	2026-12-02 20:25:42.96
893	bank:nk079zlaz20m:5:saddle seat	nk079zlaz20m	Saddle Seat	saddle seat	BANK	5	100	scraper	2026-12-02 20:25:42.96
894	bank:nk079zlaz20m:5:underwater golf	nk079zlaz20m	Underwater Golf	underwater golf	BANK	5	100	scraper	2026-12-02 20:25:42.96
895	bank:q4wprg1j3mym:0:clownfish	q4wprg1j3mym	Clownfish	clownfish	BANK	0	10	scraper	2026-12-02 20:25:43.948
896	bank:q4wprg1j3mym:0:angelfish	q4wprg1j3mym	Angelfish	angelfish	BANK	0	10	scraper	2026-12-02 20:25:43.948
897	bank:q4wprg1j3mym:0:parrotfish	q4wprg1j3mym	Parrotfish	parrotfish	BANK	0	10	scraper	2026-12-02 20:25:43.948
898	bank:q4wprg1j3mym:1:butterflyfish	q4wprg1j3mym	Butterflyfish	butterflyfish	BANK	1	15	scraper	2026-12-02 20:25:43.948
899	bank:q4wprg1j3mym:1:lionfish	q4wprg1j3mym	Lionfish	lionfish	BANK	1	15	scraper	2026-12-02 20:25:43.948
900	bank:q4wprg1j3mym:1:moray eel	q4wprg1j3mym	Moray Eel	moray eel	BANK	1	15	scraper	2026-12-02 20:25:43.948
901	bank:q4wprg1j3mym:1:maroon clownfish	q4wprg1j3mym	Maroon Clownfish	maroon clownfish	BANK	1	15	scraper	2026-12-02 20:25:43.948
902	bank:q4wprg1j3mym:2:grouper	q4wprg1j3mym	Grouper	grouper	BANK	2	30	scraper	2026-12-02 20:25:43.948
903	bank:q4wprg1j3mym:2:damselfish	q4wprg1j3mym	Damselfish	damselfish	BANK	2	30	scraper	2026-12-02 20:25:43.948
904	bank:q4wprg1j3mym:2:wrasse	q4wprg1j3mym	Wrasse	wrasse	BANK	2	30	scraper	2026-12-02 20:25:43.948
905	bank:q4wprg1j3mym:2:surgeonfish	q4wprg1j3mym	Surgeonfish	surgeonfish	BANK	2	30	scraper	2026-12-02 20:25:43.948
906	bank:q4wprg1j3mym:2:blue tang	q4wprg1j3mym	Blue Tang	blue tang	BANK	2	30	scraper	2026-12-02 20:25:43.948
907	bank:q4wprg1j3mym:2:triggerfish	q4wprg1j3mym	Triggerfish	triggerfish	BANK	2	30	scraper	2026-12-02 20:25:43.948
908	bank:q4wprg1j3mym:2:pufferfish	q4wprg1j3mym	Pufferfish	pufferfish	BANK	2	30	scraper	2026-12-02 20:25:43.948
909	bank:q4wprg1j3mym:2:reef shark	q4wprg1j3mym	Reef Shark	reef shark	BANK	2	30	scraper	2026-12-02 20:25:43.948
910	bank:q4wprg1j3mym:2:tang	q4wprg1j3mym	Tang	tang	BANK	2	30	scraper	2026-12-02 20:25:43.948
911	bank:q4wprg1j3mym:3:yellow tang	q4wprg1j3mym	Yellow Tang	yellow tang	BANK	3	60	scraper	2026-12-02 20:25:43.948
912	bank:q4wprg1j3mym:3:boxfish	q4wprg1j3mym	Boxfish	boxfish	BANK	3	60	scraper	2026-12-02 20:25:43.948
913	bank:q4wprg1j3mym:3:goby	q4wprg1j3mym	Goby	goby	BANK	3	60	scraper	2026-12-02 20:25:43.948
914	bank:q4wprg1j3mym:3:blenny	q4wprg1j3mym	Blenny	blenny	BANK	3	60	scraper	2026-12-02 20:25:43.948
915	bank:q4wprg1j3mym:3:snapper	q4wprg1j3mym	Snapper	snapper	BANK	3	60	scraper	2026-12-02 20:25:43.948
916	bank:q4wprg1j3mym:3:seahorse	q4wprg1j3mym	Seahorse	seahorse	BANK	3	60	scraper	2026-12-02 20:25:43.948
917	bank:q4wprg1j3mym:3:scorpionfish	q4wprg1j3mym	Scorpionfish	scorpionfish	BANK	3	60	scraper	2026-12-02 20:25:43.948
918	bank:q4wprg1j3mym:3:stonefish	q4wprg1j3mym	Stonefish	stonefish	BANK	3	60	scraper	2026-12-02 20:25:43.948
919	bank:q4wprg1j3mym:3:blacktip reef shark	q4wprg1j3mym	Blacktip Reef Shark	blacktip reef shark	BANK	3	60	scraper	2026-12-02 20:25:43.948
920	bank:q4wprg1j3mym:3:whitetip reef shark	q4wprg1j3mym	Whitetip Reef Shark	whitetip reef shark	BANK	3	60	scraper	2026-12-02 20:25:43.948
921	bank:q4wprg1j3mym:4:trumpetfish	q4wprg1j3mym	Trumpetfish	trumpetfish	BANK	4	85	scraper	2026-12-02 20:25:43.948
922	bank:q4wprg1j3mym:4:cardinalfish	q4wprg1j3mym	Cardinalfish	cardinalfish	BANK	4	85	scraper	2026-12-02 20:25:43.948
923	bank:q4wprg1j3mym:4:hogfish	q4wprg1j3mym	Hogfish	hogfish	BANK	4	85	scraper	2026-12-02 20:25:43.948
924	bank:q4wprg1j3mym:4:filefish	q4wprg1j3mym	Filefish	filefish	BANK	4	85	scraper	2026-12-02 20:25:43.948
925	bank:q4wprg1j3mym:4:squirrelfish	q4wprg1j3mym	Squirrelfish	squirrelfish	BANK	4	85	scraper	2026-12-02 20:25:43.948
926	bank:q4wprg1j3mym:4:batfish	q4wprg1j3mym	Batfish	batfish	BANK	4	85	scraper	2026-12-02 20:25:43.948
927	bank:q4wprg1j3mym:4:anthias	q4wprg1j3mym	Anthias	anthias	BANK	4	85	scraper	2026-12-02 20:25:43.948
928	bank:q4wprg1j3mym:4:pipefish	q4wprg1j3mym	Pipefish	pipefish	BANK	4	85	scraper	2026-12-02 20:25:43.948
929	bank:q4wprg1j3mym:4:frogfish	q4wprg1j3mym	Frogfish	frogfish	BANK	4	85	scraper	2026-12-02 20:25:43.948
930	bank:q4wprg1j3mym:4:wobbegong	q4wprg1j3mym	Wobbegong	wobbegong	BANK	4	85	scraper	2026-12-02 20:25:43.948
931	bank:q4wprg1j3mym:5:cornetfish	q4wprg1j3mym	Cornetfish	cornetfish	BANK	5	100	scraper	2026-12-02 20:25:43.948
932	bank:q4wprg1j3mym:5:fusilier	q4wprg1j3mym	Fusilier	fusilier	BANK	5	100	scraper	2026-12-02 20:25:43.948
933	bank:q4wprg1j3mym:5:soldierfish	q4wprg1j3mym	Soldierfish	soldierfish	BANK	5	100	scraper	2026-12-02 20:25:43.948
934	bank:q4wprg1j3mym:5:hawkfish	q4wprg1j3mym	Hawkfish	hawkfish	BANK	5	100	scraper	2026-12-02 20:25:43.948
935	bank:q4wprg1j3mym:5:dottyback	q4wprg1j3mym	Dottyback	dottyback	BANK	5	100	scraper	2026-12-02 20:25:43.948
936	bank:q4wprg1j3mym:5:zebra shark	q4wprg1j3mym	Zebra Shark	zebra shark	BANK	5	100	scraper	2026-12-02 20:25:43.948
937	bank:q4wprg1j3mym:5:bamboo shark	q4wprg1j3mym	Bamboo Shark	bamboo shark	BANK	5	100	scraper	2026-12-02 20:25:43.948
938	bank:q4wprg1j3mym:5:garden eel	q4wprg1j3mym	Garden Eel	garden eel	BANK	5	100	scraper	2026-12-02 20:25:43.948
939	bank:q4wprg1j3mym:5:rock beauty	q4wprg1j3mym	Rock Beauty	rock beauty	BANK	5	100	scraper	2026-12-02 20:25:43.948
940	bank:q4wprg1j3mym:5:sharpnose puffer	q4wprg1j3mym	Sharpnose Puffer	sharpnose puffer	BANK	5	100	scraper	2026-12-02 20:25:43.948
941	bank:1bk8vo27n6mz:0:shelf	1bk8vo27n6mz	Shelf	shelf	BANK	0	10	scraper	2026-12-02 20:25:44.869
942	bank:1bk8vo27n6mz:0:cabinet	1bk8vo27n6mz	Cabinet	cabinet	BANK	0	10	scraper	2026-12-02 20:25:44.869
943	bank:1bk8vo27n6mz:0:drawer	1bk8vo27n6mz	Drawer	drawer	BANK	0	10	scraper	2026-12-02 20:25:44.869
944	bank:1bk8vo27n6mz:0:dresser	1bk8vo27n6mz	Dresser	dresser	BANK	0	10	scraper	2026-12-02 20:25:44.869
945	bank:1bk8vo27n6mz:0:closet	1bk8vo27n6mz	Closet	closet	BANK	0	10	scraper	2026-12-02 20:25:44.869
946	bank:1bk8vo27n6mz:1:cupboard	1bk8vo27n6mz	Cupboard	cupboard	BANK	1	15	scraper	2026-12-02 20:25:44.869
947	bank:1bk8vo27n6mz:1:bookcase	1bk8vo27n6mz	Bookcase	bookcase	BANK	1	15	scraper	2026-12-02 20:25:44.869
948	bank:1bk8vo27n6mz:1:wardrobe	1bk8vo27n6mz	Wardrobe	wardrobe	BANK	1	15	scraper	2026-12-02 20:25:44.869
949	bank:1bk8vo27n6mz:1:chest	1bk8vo27n6mz	Chest	chest	BANK	1	15	scraper	2026-12-02 20:25:44.869
950	bank:1bk8vo27n6mz:1:trunk	1bk8vo27n6mz	Trunk	trunk	BANK	1	15	scraper	2026-12-02 20:25:44.869
951	bank:1bk8vo27n6mz:1:armoire	1bk8vo27n6mz	Armoire	armoire	BANK	1	15	scraper	2026-12-02 20:25:44.869
952	bank:1bk8vo27n6mz:1:box	1bk8vo27n6mz	Box	box	BANK	1	15	scraper	2026-12-02 20:25:44.869
953	bank:1bk8vo27n6mz:1:bin	1bk8vo27n6mz	Bin	bin	BANK	1	15	scraper	2026-12-02 20:25:44.869
954	bank:1bk8vo27n6mz:1:basket	1bk8vo27n6mz	Basket	basket	BANK	1	15	scraper	2026-12-02 20:25:44.869
955	bank:1bk8vo27n6mz:2:bookshelf	1bk8vo27n6mz	Bookshelf	bookshelf	BANK	2	30	scraper	2026-12-02 20:25:44.869
956	bank:1bk8vo27n6mz:2:sideboard	1bk8vo27n6mz	Sideboard	sideboard	BANK	2	30	scraper	2026-12-02 20:25:44.869
957	bank:1bk8vo27n6mz:2:hutch	1bk8vo27n6mz	Hutch	hutch	BANK	2	30	scraper	2026-12-02 20:25:44.869
958	bank:1bk8vo27n6mz:2:credenza	1bk8vo27n6mz	Credenza	credenza	BANK	2	30	scraper	2026-12-02 20:25:44.869
959	bank:1bk8vo27n6mz:2:buffet	1bk8vo27n6mz	Buffet	buffet	BANK	2	30	scraper	2026-12-02 20:25:44.869
960	bank:1bk8vo27n6mz:2:filing cabinet	1bk8vo27n6mz	Filing Cabinet	filing cabinet	BANK	2	30	scraper	2026-12-02 20:25:44.869
961	bank:1bk8vo27n6mz:2:storage ottoman	1bk8vo27n6mz	Storage Ottoman	storage ottoman	BANK	2	30	scraper	2026-12-02 20:25:44.869
962	bank:1bk8vo27n6mz:2:tv stand	1bk8vo27n6mz	TV Stand	tv stand	BANK	2	30	scraper	2026-12-02 20:25:44.869
963	bank:1bk8vo27n6mz:2:media console	1bk8vo27n6mz	Media Console	media console	BANK	2	30	scraper	2026-12-02 20:25:44.869
964	bank:1bk8vo27n6mz:2:file cabinet	1bk8vo27n6mz	File Cabinet	file cabinet	BANK	2	30	scraper	2026-12-02 20:25:44.869
965	bank:1bk8vo27n6mz:3:ottoman	1bk8vo27n6mz	Ottoman	ottoman	BANK	3	60	scraper	2026-12-02 20:25:44.869
966	bank:1bk8vo27n6mz:3:truckle bed	1bk8vo27n6mz	Truckle Bed	truckle bed	BANK	3	60	scraper	2026-12-02 20:25:44.869
967	bank:1bk8vo27n6mz:3:bureau	1bk8vo27n6mz	Bureau	bureau	BANK	3	60	scraper	2026-12-02 20:25:44.869
968	bank:1bk8vo27n6mz:3:dry sink	1bk8vo27n6mz	Dry Sink	dry sink	BANK	3	60	scraper	2026-12-02 20:25:44.869
969	bank:1bk8vo27n6mz:3:pie safe	1bk8vo27n6mz	Pie Safe	pie safe	BANK	3	60	scraper	2026-12-02 20:25:44.869
970	bank:1bk8vo27n6mz:3:hoosier cabinet	1bk8vo27n6mz	Hoosier Cabinet	hoosier cabinet	BANK	3	60	scraper	2026-12-02 20:25:44.869
971	bank:1bk8vo27n6mz:3:spice cabinet	1bk8vo27n6mz	Spice Cabinet	spice cabinet	BANK	3	60	scraper	2026-12-02 20:25:44.869
972	bank:1bk8vo27n6mz:3:wall unit	1bk8vo27n6mz	Wall Unit	wall unit	BANK	3	60	scraper	2026-12-02 20:25:44.869
973	bank:1bk8vo27n6mz:3:storage wardrobe	1bk8vo27n6mz	Storage Wardrobe	storage wardrobe	BANK	3	60	scraper	2026-12-02 20:25:44.869
974	bank:1bk8vo27n6mz:3:corner cabinet	1bk8vo27n6mz	Corner Cabinet	corner cabinet	BANK	3	60	scraper	2026-12-02 20:25:44.869
975	bank:1bk8vo27n6mz:4:stacking cabinet	1bk8vo27n6mz	Stacking Cabinet	stacking cabinet	BANK	4	85	scraper	2026-12-02 20:25:44.869
976	bank:1bk8vo27n6mz:4:tambour cabinet	1bk8vo27n6mz	Tambour Cabinet	tambour cabinet	BANK	4	85	scraper	2026-12-02 20:25:44.869
977	bank:1bk8vo27n6mz:4:barrister bookcase	1bk8vo27n6mz	Barrister Bookcase	barrister bookcase	BANK	4	85	scraper	2026-12-02 20:25:44.869
978	bank:1bk8vo27n6mz:4:collecting cabinet	1bk8vo27n6mz	Collecting Cabinet	collecting cabinet	BANK	4	85	scraper	2026-12-02 20:25:44.869
979	bank:1bk8vo27n6mz:4:mise en place cart	1bk8vo27n6mz	Mise En Place Cart	mise en place cart	BANK	4	85	scraper	2026-12-02 20:25:44.869
980	bank:1bk8vo27n6mz:4:butler tray stand	1bk8vo27n6mz	Butler Tray Stand	butler tray stand	BANK	4	85	scraper	2026-12-02 20:25:44.869
981	bank:1bk8vo27n6mz:4:canterbury	1bk8vo27n6mz	Canterbury	canterbury	BANK	4	85	scraper	2026-12-02 20:25:44.869
982	bank:1bk8vo27n6mz:4:cabinetmakers chest	1bk8vo27n6mz	Cabinetmaker's Chest	cabinetmakers chest	BANK	4	85	scraper	2026-12-02 20:25:44.869
983	bank:1bk8vo27n6mz:4:campaign chest	1bk8vo27n6mz	Campaign Chest	campaign chest	BANK	4	85	scraper	2026-12-02 20:25:44.869
984	bank:1bk8vo27n6mz:4:coffer	1bk8vo27n6mz	Coffer	coffer	BANK	4	85	scraper	2026-12-02 20:25:44.869
985	bank:1bk8vo27n6mz:5:dower chest	1bk8vo27n6mz	Dower Chest	dower chest	BANK	5	100	scraper	2026-12-02 20:25:44.869
986	bank:1bk8vo27n6mz:5:muniment chest	1bk8vo27n6mz	Muniment Chest	muniment chest	BANK	5	100	scraper	2026-12-02 20:25:44.869
987	bank:1bk8vo27n6mz:5:clothes press	1bk8vo27n6mz	Clothes Press	clothes press	BANK	5	100	scraper	2026-12-02 20:25:44.869
988	bank:1bk8vo27n6mz:5:scriban	1bk8vo27n6mz	Scriban	scriban	BANK	5	100	scraper	2026-12-02 20:25:44.869
989	bank:1bk8vo27n6mz:5:boulle cabinet	1bk8vo27n6mz	Boulle Cabinet	boulle cabinet	BANK	5	100	scraper	2026-12-02 20:25:44.869
990	bank:1bk8vo27n6mz:5:vargueno	1bk8vo27n6mz	Vargueno	vargueno	BANK	5	100	scraper	2026-12-02 20:25:44.869
991	bank:1bk8vo27n6mz:5:cha tansu	1bk8vo27n6mz	Cha Tansu	cha tansu	BANK	5	100	scraper	2026-12-02 20:25:44.869
992	bank:1bk8vo27n6mz:5:almirah	1bk8vo27n6mz	Almirah	almirah	BANK	5	100	scraper	2026-12-02 20:25:44.869
993	bank:1bk8vo27n6mz:5:kist	1bk8vo27n6mz	Kist	kist	BANK	5	100	scraper	2026-12-02 20:25:44.869
994	bank:1bk8vo27n6mz:5:herbarium cabinet	1bk8vo27n6mz	Herbarium Cabinet	herbarium cabinet	BANK	5	100	scraper	2026-12-02 20:25:44.869
995	bank:1am5rjzscgmb:0:paper	1am5rjzscgmb	Paper	paper	BANK	0	10	scraper	2026-12-02 20:25:45.785
996	bank:1am5rjzscgmb:0:book	1am5rjzscgmb	Book	book	BANK	0	10	scraper	2026-12-02 20:25:45.785
997	bank:1am5rjzscgmb:0:newspaper	1am5rjzscgmb	Newspaper	newspaper	BANK	0	10	scraper	2026-12-02 20:25:45.785
998	bank:1am5rjzscgmb:0:letter	1am5rjzscgmb	Letter	letter	BANK	0	10	scraper	2026-12-02 20:25:45.785
999	bank:1am5rjzscgmb:0:envelope	1am5rjzscgmb	Envelope	envelope	BANK	0	10	scraper	2026-12-02 20:25:45.785
1000	bank:1am5rjzscgmb:1:notebook	1am5rjzscgmb	Notebook	notebook	BANK	1	15	scraper	2026-12-02 20:25:45.785
1001	bank:1am5rjzscgmb:1:cardboard box	1am5rjzscgmb	Cardboard Box	cardboard box	BANK	1	15	scraper	2026-12-02 20:25:45.785
1002	bank:1am5rjzscgmb:1:paper bag	1am5rjzscgmb	Paper Bag	paper bag	BANK	1	15	scraper	2026-12-02 20:25:45.785
1003	bank:1am5rjzscgmb:1:birthday card	1am5rjzscgmb	Birthday Card	birthday card	BANK	1	15	scraper	2026-12-02 20:25:45.785
1004	bank:1am5rjzscgmb:1:greeting card	1am5rjzscgmb	Greeting Card	greeting card	BANK	1	15	scraper	2026-12-02 20:25:45.785
1005	bank:1am5rjzscgmb:1:magazine	1am5rjzscgmb	Magazine	magazine	BANK	1	15	scraper	2026-12-02 20:25:45.785
1006	bank:1am5rjzscgmb:1:flyer	1am5rjzscgmb	Flyer	flyer	BANK	1	15	scraper	2026-12-02 20:25:45.785
1007	bank:1am5rjzscgmb:1:poster	1am5rjzscgmb	Poster	poster	BANK	1	15	scraper	2026-12-02 20:25:45.785
1008	bank:1am5rjzscgmb:1:calendar	1am5rjzscgmb	Calendar	calendar	BANK	1	15	scraper	2026-12-02 20:25:45.785
1009	bank:1am5rjzscgmb:1:paper plate	1am5rjzscgmb	Paper Plate	paper plate	BANK	1	15	scraper	2026-12-02 20:25:45.785
1010	bank:1am5rjzscgmb:2:paper cup	1am5rjzscgmb	Paper Cup	paper cup	BANK	2	30	scraper	2026-12-02 20:25:45.785
1011	bank:1am5rjzscgmb:2:paper towel	1am5rjzscgmb	Paper Towel	paper towel	BANK	2	30	scraper	2026-12-02 20:25:45.785
1012	bank:1am5rjzscgmb:2:tissue paper	1am5rjzscgmb	Tissue Paper	tissue paper	BANK	2	30	scraper	2026-12-02 20:25:45.785
1013	bank:1am5rjzscgmb:2:wrapping paper	1am5rjzscgmb	Wrapping Paper	wrapping paper	BANK	2	30	scraper	2026-12-02 20:25:45.785
1014	bank:1am5rjzscgmb:2:wallpaper	1am5rjzscgmb	Wallpaper	wallpaper	BANK	2	30	scraper	2026-12-02 20:25:45.785
1015	bank:1am5rjzscgmb:2:coffee filter	1am5rjzscgmb	Coffee Filter	coffee filter	BANK	2	30	scraper	2026-12-02 20:25:45.785
1016	bank:1am5rjzscgmb:2:filter paper	1am5rjzscgmb	Filter Paper	filter paper	BANK	2	30	scraper	2026-12-02 20:25:45.785
1017	bank:1am5rjzscgmb:2:paper napkin	1am5rjzscgmb	Paper Napkin	paper napkin	BANK	2	30	scraper	2026-12-02 20:25:45.785
1018	bank:1am5rjzscgmb:2:paper straw	1am5rjzscgmb	Paper Straw	paper straw	BANK	2	30	scraper	2026-12-02 20:25:45.785
1019	bank:1am5rjzscgmb:2:paper lantern	1am5rjzscgmb	Paper Lantern	paper lantern	BANK	2	30	scraper	2026-12-02 20:25:45.785
1020	bank:1am5rjzscgmb:3:paper fan blade	1am5rjzscgmb	Paper Fan Blade	paper fan blade	BANK	3	60	scraper	2026-12-02 20:25:45.785
1021	bank:1am5rjzscgmb:3:paper bible cover	1am5rjzscgmb	Paper Bible Cover	paper bible cover	BANK	3	60	scraper	2026-12-02 20:25:45.785
1022	bank:1am5rjzscgmb:3:paper pulp mold	1am5rjzscgmb	Paper Pulp Mold	paper pulp mold	BANK	3	60	scraper	2026-12-02 20:25:45.785
1023	bank:1am5rjzscgmb:3:papier mache mask	1am5rjzscgmb	Papier-Mache Mask	papier mache mask	BANK	3	60	scraper	2026-12-02 20:25:45.785
1024	bank:1am5rjzscgmb:3:papier mache bowl	1am5rjzscgmb	Papier-Mache Bowl	papier mache bowl	BANK	3	60	scraper	2026-12-02 20:25:45.785
1025	bank:1am5rjzscgmb:3:paper mache vase	1am5rjzscgmb	Paper Mache Vase	paper mache vase	BANK	3	60	scraper	2026-12-02 20:25:45.785
1026	bank:1am5rjzscgmb:3:paper lantern shade	1am5rjzscgmb	Paper Lantern Shade	paper lantern shade	BANK	3	60	scraper	2026-12-02 20:25:45.785
1027	bank:1am5rjzscgmb:3:paper seed pot	1am5rjzscgmb	Paper Seed Pot	paper seed pot	BANK	3	60	scraper	2026-12-02 20:25:45.785
1028	bank:1am5rjzscgmb:3:paper address label	1am5rjzscgmb	Paper Address Label	paper address label	BANK	3	60	scraper	2026-12-02 20:25:45.785
1029	bank:1am5rjzscgmb:3:paper tag	1am5rjzscgmb	Paper Tag	paper tag	BANK	3	60	scraper	2026-12-02 20:25:45.785
1030	bank:1am5rjzscgmb:4:paper theater	1am5rjzscgmb	Paper Theater	paper theater	BANK	4	85	scraper	2026-12-02 20:25:45.785
1031	bank:1am5rjzscgmb:4:paper diorama	1am5rjzscgmb	Paper Diorama	paper diorama	BANK	4	85	scraper	2026-12-02 20:25:45.785
1032	bank:1am5rjzscgmb:4:paper model	1am5rjzscgmb	Paper Model	paper model	BANK	4	85	scraper	2026-12-02 20:25:45.785
1033	bank:1am5rjzscgmb:4:paper prototype	1am5rjzscgmb	Paper Prototype	paper prototype	BANK	4	85	scraper	2026-12-02 20:25:45.785
1034	bank:1am5rjzscgmb:4:paper mockup	1am5rjzscgmb	Paper Mockup	paper mockup	BANK	4	85	scraper	2026-12-02 20:25:45.785
1035	bank:1am5rjzscgmb:4:paper template	1am5rjzscgmb	Paper Template	paper template	BANK	4	85	scraper	2026-12-02 20:25:45.785
1036	bank:1am5rjzscgmb:4:paper stencil	1am5rjzscgmb	Paper Stencil	paper stencil	BANK	4	85	scraper	2026-12-02 20:25:45.785
1037	bank:1am5rjzscgmb:4:paper cutout	1am5rjzscgmb	Paper Cutout	paper cutout	BANK	4	85	scraper	2026-12-02 20:25:45.785
1038	bank:1am5rjzscgmb:4:paper silhouette	1am5rjzscgmb	Paper Silhouette	paper silhouette	BANK	4	85	scraper	2026-12-02 20:25:45.785
1039	bank:1am5rjzscgmb:4:paper collage	1am5rjzscgmb	Paper Collage	paper collage	BANK	4	85	scraper	2026-12-02 20:25:45.785
1040	bank:1am5rjzscgmb:5:paper effigy	1am5rjzscgmb	Paper Effigy	paper effigy	BANK	5	100	scraper	2026-12-02 20:25:45.785
1041	bank:1am5rjzscgmb:5:paper maquette	1am5rjzscgmb	Paper Maquette	paper maquette	BANK	5	100	scraper	2026-12-02 20:25:45.785
1042	bank:1am5rjzscgmb:5:pattern tissue	1am5rjzscgmb	Pattern Tissue	pattern tissue	BANK	5	100	scraper	2026-12-02 20:25:45.785
1043	bank:1am5rjzscgmb:5:glassine envelope	1am5rjzscgmb	Glassine Envelope	glassine envelope	BANK	5	100	scraper	2026-12-02 20:25:45.785
1044	bank:r73jzx1068vu:0:tokyo	r73jzx1068vu	Tokyo	tokyo	BANK	0	10	scraper	2026-12-02 20:25:46.723
1045	bank:r73jzx1068vu:0:beijing	r73jzx1068vu	Beijing	beijing	BANK	0	10	scraper	2026-12-02 20:25:46.723
1046	bank:r73jzx1068vu:0:seoul	r73jzx1068vu	Seoul	seoul	BANK	0	10	scraper	2026-12-02 20:25:46.723
1047	bank:r73jzx1068vu:0:new delhi	r73jzx1068vu	New Delhi	new delhi	BANK	0	10	scraper	2026-12-02 20:25:46.723
1048	bank:r73jzx1068vu:0:bangkok	r73jzx1068vu	Bangkok	bangkok	BANK	0	10	scraper	2026-12-02 20:25:46.723
1049	bank:r73jzx1068vu:0:damascus	r73jzx1068vu	Damascus	damascus	BANK	0	10	scraper	2026-12-02 20:25:46.723
1050	bank:r73jzx1068vu:1:singapore	r73jzx1068vu	Singapore	singapore	BANK	1	15	scraper	2026-12-02 20:25:46.723
1051	bank:r73jzx1068vu:1:kuala lumpur	r73jzx1068vu	Kuala Lumpur	kuala lumpur	BANK	1	15	scraper	2026-12-02 20:25:46.723
1052	bank:r73jzx1068vu:1:jakarta	r73jzx1068vu	Jakarta	jakarta	BANK	1	15	scraper	2026-12-02 20:25:46.723
1053	bank:r73jzx1068vu:1:manila	r73jzx1068vu	Manila	manila	BANK	1	15	scraper	2026-12-02 20:25:46.723
1054	bank:r73jzx1068vu:1:hanoi	r73jzx1068vu	Hanoi	hanoi	BANK	1	15	scraper	2026-12-02 20:25:46.723
1055	bank:r73jzx1068vu:1:taipei	r73jzx1068vu	Taipei	taipei	BANK	1	15	scraper	2026-12-02 20:25:46.723
1056	bank:r73jzx1068vu:1:riyadh	r73jzx1068vu	Riyadh	riyadh	BANK	1	15	scraper	2026-12-02 20:25:46.723
1057	bank:r73jzx1068vu:1:tehran	r73jzx1068vu	Tehran	tehran	BANK	1	15	scraper	2026-12-02 20:25:46.723
1058	bank:r73jzx1068vu:1:islamabad	r73jzx1068vu	Islamabad	islamabad	BANK	1	15	scraper	2026-12-02 20:25:46.723
1059	bank:r73jzx1068vu:1:ankara	r73jzx1068vu	Ankara	ankara	BANK	1	15	scraper	2026-12-02 20:25:46.723
1060	bank:r73jzx1068vu:2:ulaanbaatar	r73jzx1068vu	Ulaanbaatar	ulaanbaatar	BANK	2	30	scraper	2026-12-02 20:25:46.723
1061	bank:r73jzx1068vu:2:dhaka	r73jzx1068vu	Dhaka	dhaka	BANK	2	30	scraper	2026-12-02 20:25:46.723
1062	bank:r73jzx1068vu:2:abu dhabi	r73jzx1068vu	Abu Dhabi	abu dhabi	BANK	2	30	scraper	2026-12-02 20:25:46.723
1063	bank:r73jzx1068vu:2:astana	r73jzx1068vu	Astana	astana	BANK	2	30	scraper	2026-12-02 20:25:46.723
1064	bank:r73jzx1068vu:2:baku	r73jzx1068vu	Baku	baku	BANK	2	30	scraper	2026-12-02 20:25:46.723
1065	bank:r73jzx1068vu:2:tbilisi	r73jzx1068vu	Tbilisi	tbilisi	BANK	2	30	scraper	2026-12-02 20:25:46.723
1066	bank:r73jzx1068vu:2:yerevan	r73jzx1068vu	Yerevan	yerevan	BANK	2	30	scraper	2026-12-02 20:25:46.723
1067	bank:r73jzx1068vu:2:kathmandu	r73jzx1068vu	Kathmandu	kathmandu	BANK	2	30	scraper	2026-12-02 20:25:46.723
1068	bank:r73jzx1068vu:2:colombo	r73jzx1068vu	Colombo	colombo	BANK	2	30	scraper	2026-12-02 20:25:46.723
1069	bank:r73jzx1068vu:2:vientiane	r73jzx1068vu	Vientiane	vientiane	BANK	2	30	scraper	2026-12-02 20:25:46.723
1070	bank:r73jzx1068vu:3:bandar seri begawan	r73jzx1068vu	Bandar Seri Begawan	bandar seri begawan	BANK	3	60	scraper	2026-12-02 20:25:46.723
1071	bank:r73jzx1068vu:3:nicosia	r73jzx1068vu	Nicosia	nicosia	BANK	3	60	scraper	2026-12-02 20:25:46.723
1072	bank:r73jzx1068vu:3:asgabat	r73jzx1068vu	Aşgabat	asgabat	BANK	3	60	scraper	2026-12-02 20:25:46.723
1073	bank:r73jzx1068vu:3:rangoon	r73jzx1068vu	Rangoon	rangoon	BANK	3	60	scraper	2026-12-02 20:25:46.723
1074	bank:r73jzx1068vu:3:lhasa	r73jzx1068vu	Lhasa	lhasa	BANK	3	60	scraper	2026-12-02 20:25:46.723
1075	bank:r73jzx1068vu:3:dili	r73jzx1068vu	Dili	dili	BANK	3	60	scraper	2026-12-02 20:25:46.723
1076	bank:r73jzx1068vu:3:sri jayawardenepura kotte	r73jzx1068vu	Sri Jayawardenepura Kotte	sri jayawardenepura kotte	BANK	3	60	scraper	2026-12-02 20:25:46.723
1077	bank:r73jzx1068vu:3:hong kong	r73jzx1068vu	Hong Kong	hong kong	BANK	3	60	scraper	2026-12-02 20:25:46.723
1078	bank:r73jzx1068vu:4:manama	r73jzx1068vu	Manama	manama	BANK	4	85	scraper	2026-12-02 20:25:46.723
1079	bank:r73jzx1068vu:4:dacca	r73jzx1068vu	Dacca	dacca	BANK	4	85	scraper	2026-12-02 20:25:46.723
1080	bank:r73jzx1068vu:4:georgetown	r73jzx1068vu	Georgetown	georgetown	BANK	4	85	scraper	2026-12-02 20:25:46.723
1081	bank:r73jzx1068vu:4:macau	r73jzx1068vu	Macau	macau	BANK	4	85	scraper	2026-12-02 20:25:46.723
1082	bank:r73jzx1068vu:4:kota kinabalu	r73jzx1068vu	Kota Kinabalu	kota kinabalu	BANK	4	85	scraper	2026-12-02 20:25:46.723
1083	bank:r73jzx1068vu:4:aden	r73jzx1068vu	Aden	aden	BANK	4	85	scraper	2026-12-02 20:25:46.723
1084	bank:r73jzx1068vu:4:almaty	r73jzx1068vu	Almaty	almaty	BANK	4	85	scraper	2026-12-02 20:25:46.723
1085	bank:r73jzx1068vu:4:ramallah	r73jzx1068vu	Ramallah	ramallah	BANK	4	85	scraper	2026-12-02 20:25:46.723
1086	bank:r73jzx1068vu:5:erbil	r73jzx1068vu	Erbil	erbil	BANK	5	100	scraper	2026-12-02 20:25:46.723
1087	bank:r73jzx1068vu:5:kandy	r73jzx1068vu	Kandy	kandy	BANK	5	100	scraper	2026-12-02 20:25:46.723
1088	bank:r73jzx1068vu:5:nusantara	r73jzx1068vu	Nusantara	nusantara	BANK	5	100	scraper	2026-12-02 20:25:46.723
1089	bank:r73jzx1068vu:5:putrajaya	r73jzx1068vu	Putrajaya	putrajaya	BANK	5	100	scraper	2026-12-02 20:25:46.723
1090	bank:13xfv0jzc3o8:0:zebra	13xfv0jzc3o8	Zebra	zebra	BANK	0	10	scraper	2026-12-02 20:26:55.494
1091	bank:13xfv0jzc3o8:0:tiger	13xfv0jzc3o8	Tiger	tiger	BANK	0	10	scraper	2026-12-02 20:26:55.494
1092	bank:13xfv0jzc3o8:0:leopard	13xfv0jzc3o8	Leopard	leopard	BANK	0	10	scraper	2026-12-02 20:26:55.494
1093	bank:13xfv0jzc3o8:0:cheetah	13xfv0jzc3o8	Cheetah	cheetah	BANK	0	10	scraper	2026-12-02 20:26:55.494
1094	bank:13xfv0jzc3o8:0:giraffe	13xfv0jzc3o8	Giraffe	giraffe	BANK	0	10	scraper	2026-12-02 20:26:55.494
1095	bank:13xfv0jzc3o8:0:dalmatian	13xfv0jzc3o8	Dalmatian	dalmatian	BANK	0	10	scraper	2026-12-02 20:26:55.494
1096	bank:13xfv0jzc3o8:0:ladybug	13xfv0jzc3o8	Ladybug	ladybug	BANK	0	10	scraper	2026-12-02 20:26:55.494
1097	bank:13xfv0jzc3o8:0:skunk	13xfv0jzc3o8	Skunk	skunk	BANK	0	10	scraper	2026-12-02 20:26:55.494
1098	bank:13xfv0jzc3o8:0:jaguar	13xfv0jzc3o8	Jaguar	jaguar	BANK	0	10	scraper	2026-12-02 20:26:55.494
1099	bank:13xfv0jzc3o8:0:bee	13xfv0jzc3o8	Bee	bee	BANK	0	10	scraper	2026-12-02 20:26:55.494
1100	bank:13xfv0jzc3o8:1:bumblebee	13xfv0jzc3o8	Bumblebee	bumblebee	BANK	1	15	scraper	2026-12-02 20:26:55.494
1101	bank:13xfv0jzc3o8:1:hyena	13xfv0jzc3o8	Hyena	hyena	BANK	1	15	scraper	2026-12-02 20:26:55.494
1102	bank:13xfv0jzc3o8:1:chipmunk	13xfv0jzc3o8	Chipmunk	chipmunk	BANK	1	15	scraper	2026-12-02 20:26:55.494
1103	bank:13xfv0jzc3o8:1:raccoon	13xfv0jzc3o8	Raccoon	raccoon	BANK	1	15	scraper	2026-12-02 20:26:55.494
1104	bank:13xfv0jzc3o8:1:okapi	13xfv0jzc3o8	Okapi	okapi	BANK	1	15	scraper	2026-12-02 20:26:55.494
1105	bank:13xfv0jzc3o8:1:snow leopard	13xfv0jzc3o8	Snow Leopard	snow leopard	BANK	1	15	scraper	2026-12-02 20:26:55.494
1106	bank:13xfv0jzc3o8:1:clownfish	13xfv0jzc3o8	Clownfish	clownfish	BANK	1	15	scraper	2026-12-02 20:26:55.494
1107	bank:13xfv0jzc3o8:1:fawn	13xfv0jzc3o8	Fawn	fawn	BANK	1	15	scraper	2026-12-02 20:26:55.494
1108	bank:13xfv0jzc3o8:1:cow	13xfv0jzc3o8	Cow	cow	BANK	1	15	scraper	2026-12-02 20:26:55.494
1109	bank:13xfv0jzc3o8:1:wasp	13xfv0jzc3o8	Wasp	wasp	BANK	1	15	scraper	2026-12-02 20:26:55.494
1110	bank:13xfv0jzc3o8:2:whale shark	13xfv0jzc3o8	Whale Shark	whale shark	BANK	2	30	scraper	2026-12-02 20:26:55.494
1111	bank:13xfv0jzc3o8:2:badger	13xfv0jzc3o8	Badger	badger	BANK	2	30	scraper	2026-12-02 20:26:55.494
1112	bank:13xfv0jzc3o8:2:ring tailed lemur	13xfv0jzc3o8	Ring-Tailed Lemur	ring tailed lemur	BANK	2	30	scraper	2026-12-02 20:26:55.494
1113	bank:13xfv0jzc3o8:2:leopard gecko	13xfv0jzc3o8	Leopard Gecko	leopard gecko	BANK	2	30	scraper	2026-12-02 20:26:55.494
1114	bank:13xfv0jzc3o8:2:poison dart frog	13xfv0jzc3o8	Poison Dart Frog	poison dart frog	BANK	2	30	scraper	2026-12-02 20:26:55.494
1115	bank:13xfv0jzc3o8:2:coral snake	13xfv0jzc3o8	Coral Snake	coral snake	BANK	2	30	scraper	2026-12-02 20:26:55.494
1116	bank:13xfv0jzc3o8:2:garter snake	13xfv0jzc3o8	Garter Snake	garter snake	BANK	2	30	scraper	2026-12-02 20:26:55.494
1117	bank:13xfv0jzc3o8:2:angelfish	13xfv0jzc3o8	Angelfish	angelfish	BANK	2	30	scraper	2026-12-02 20:26:55.494
1118	bank:13xfv0jzc3o8:2:lionfish	13xfv0jzc3o8	Lionfish	lionfish	BANK	2	30	scraper	2026-12-02 20:26:55.494
1119	bank:13xfv0jzc3o8:2:yellowjacket	13xfv0jzc3o8	Yellowjacket	yellowjacket	BANK	2	30	scraper	2026-12-02 20:26:55.494
1120	bank:13xfv0jzc3o8:3:milk snake	13xfv0jzc3o8	Milk Snake	milk snake	BANK	3	60	scraper	2026-12-02 20:26:55.494
1121	bank:13xfv0jzc3o8:3:gila monster	13xfv0jzc3o8	Gila Monster	gila monster	BANK	3	60	scraper	2026-12-02 20:26:55.494
1122	bank:13xfv0jzc3o8:3:leopard tortoise	13xfv0jzc3o8	Leopard Tortoise	leopard tortoise	BANK	3	60	scraper	2026-12-02 20:26:55.494
1123	bank:13xfv0jzc3o8:3:fire salamander	13xfv0jzc3o8	Fire Salamander	fire salamander	BANK	3	60	scraper	2026-12-02 20:26:55.494
1124	bank:13xfv0jzc3o8:3:spotted salamander	13xfv0jzc3o8	Spotted Salamander	spotted salamander	BANK	3	60	scraper	2026-12-02 20:26:55.494
1125	bank:13xfv0jzc3o8:3:moorish idol	13xfv0jzc3o8	Moorish Idol	moorish idol	BANK	3	60	scraper	2026-12-02 20:26:55.494
1126	bank:13xfv0jzc3o8:3:zebra mussel	13xfv0jzc3o8	Zebra Mussel	zebra mussel	BANK	3	60	scraper	2026-12-02 20:26:55.494
1127	bank:13xfv0jzc3o8:3:chital	13xfv0jzc3o8	Chital	chital	BANK	3	60	scraper	2026-12-02 20:26:55.494
1128	bank:13xfv0jzc3o8:3:bongo	13xfv0jzc3o8	Bongo	bongo	BANK	3	60	scraper	2026-12-02 20:26:55.494
1129	bank:13xfv0jzc3o8:3:kudu	13xfv0jzc3o8	Kudu	kudu	BANK	3	60	scraper	2026-12-02 20:26:55.494
1130	bank:13xfv0jzc3o8:4:numbat	13xfv0jzc3o8	Numbat	numbat	BANK	4	85	scraper	2026-12-02 20:26:55.494
1131	bank:13xfv0jzc3o8:4:margay	13xfv0jzc3o8	Margay	margay	BANK	4	85	scraper	2026-12-02 20:26:55.494
1132	bank:13xfv0jzc3o8:4:nyala	13xfv0jzc3o8	Nyala	nyala	BANK	4	85	scraper	2026-12-02 20:26:55.494
1133	bank:13xfv0jzc3o8:4:zebra shark	13xfv0jzc3o8	Zebra Shark	zebra shark	BANK	4	85	scraper	2026-12-02 20:26:55.494
1134	bank:13xfv0jzc3o8:4:spotted eagle ray	13xfv0jzc3o8	Spotted Eagle Ray	spotted eagle ray	BANK	4	85	scraper	2026-12-02 20:26:55.494
1135	bank:13xfv0jzc3o8:4:spotted dolphin	13xfv0jzc3o8	Spotted Dolphin	spotted dolphin	BANK	4	85	scraper	2026-12-02 20:26:55.494
1136	bank:13xfv0jzc3o8:4:banded mongoose	13xfv0jzc3o8	Banded Mongoose	banded mongoose	BANK	4	85	scraper	2026-12-02 20:26:55.494
1137	bank:13xfv0jzc3o8:4:quoll	13xfv0jzc3o8	Quoll	quoll	BANK	4	85	scraper	2026-12-02 20:26:55.494
1138	bank:13xfv0jzc3o8:4:tiger salamander	13xfv0jzc3o8	Tiger Salamander	tiger salamander	BANK	4	85	scraper	2026-12-02 20:26:55.494
1139	bank:13xfv0jzc3o8:4:hoverfly	13xfv0jzc3o8	Hoverfly	hoverfly	BANK	4	85	scraper	2026-12-02 20:26:55.494
1140	bank:13xfv0jzc3o8:5:zebra duiker	13xfv0jzc3o8	Zebra Duiker	zebra duiker	BANK	5	100	scraper	2026-12-02 20:26:55.494
1141	bank:13xfv0jzc3o8:5:ringed seal	13xfv0jzc3o8	Ringed Seal	ringed seal	BANK	5	100	scraper	2026-12-02 20:26:55.494
1142	bank:13xfv0jzc3o8:5:thirteen lined ground squirrel	13xfv0jzc3o8	Thirteen-Lined Ground Squirrel	thirteen lined ground squirrel	BANK	5	100	scraper	2026-12-02 20:26:55.494
1143	bank:13xfv0jzc3o8:5:striped possum	13xfv0jzc3o8	Striped Possum	striped possum	BANK	5	100	scraper	2026-12-02 20:26:55.494
1144	bank:z8p7ua1h2jr7:0:hand	z8p7ua1h2jr7	Hand	hand	BANK	0	10	scraper	2026-12-02 20:26:56.364
1145	bank:z8p7ua1h2jr7:0:head	z8p7ua1h2jr7	Head	head	BANK	0	10	scraper	2026-12-02 20:26:56.364
1146	bank:z8p7ua1h2jr7:0:foot	z8p7ua1h2jr7	Foot	foot	BANK	0	10	scraper	2026-12-02 20:26:56.364
1147	bank:z8p7ua1h2jr7:0:face	z8p7ua1h2jr7	Face	face	BANK	0	10	scraper	2026-12-02 20:26:56.364
1148	bank:z8p7ua1h2jr7:0:eye	z8p7ua1h2jr7	Eye	eye	BANK	0	10	scraper	2026-12-02 20:26:56.364
1149	bank:z8p7ua1h2jr7:1:elbow	z8p7ua1h2jr7	Elbow	elbow	BANK	1	15	scraper	2026-12-02 20:26:56.364
1150	bank:z8p7ua1h2jr7:1:ankle	z8p7ua1h2jr7	Ankle	ankle	BANK	1	15	scraper	2026-12-02 20:26:56.364
1151	bank:z8p7ua1h2jr7:1:stomach	z8p7ua1h2jr7	Stomach	stomach	BANK	1	15	scraper	2026-12-02 20:26:56.364
1152	bank:z8p7ua1h2jr7:1:cheek	z8p7ua1h2jr7	Cheek	cheek	BANK	1	15	scraper	2026-12-02 20:26:56.364
1153	bank:z8p7ua1h2jr7:2:ear	z8p7ua1h2jr7	Ear	ear	BANK	2	30	scraper	2026-12-02 20:26:56.364
1154	bank:z8p7ua1h2jr7:2:knee	z8p7ua1h2jr7	Knee	knee	BANK	2	30	scraper	2026-12-02 20:26:56.364
1155	bank:z8p7ua1h2jr7:2:throat	z8p7ua1h2jr7	Throat	throat	BANK	2	30	scraper	2026-12-02 20:26:56.364
1156	bank:z8p7ua1h2jr7:2:finger	z8p7ua1h2jr7	Finger	finger	BANK	2	30	scraper	2026-12-02 20:26:56.364
1157	bank:z8p7ua1h2jr7:2:navel	z8p7ua1h2jr7	Navel	navel	BANK	2	30	scraper	2026-12-02 20:26:56.364
1158	bank:z8p7ua1h2jr7:2:spine	z8p7ua1h2jr7	Spine	spine	BANK	2	30	scraper	2026-12-02 20:26:56.364
1159	bank:z8p7ua1h2jr7:2:temple	z8p7ua1h2jr7	Temple	temple	BANK	2	30	scraper	2026-12-02 20:26:56.364
1160	bank:z8p7ua1h2jr7:2:mouth	z8p7ua1h2jr7	Mouth	mouth	BANK	2	30	scraper	2026-12-02 20:26:56.364
1161	bank:z8p7ua1h2jr7:2:nose	z8p7ua1h2jr7	Nose	nose	BANK	2	30	scraper	2026-12-02 20:26:56.364
1162	bank:z8p7ua1h2jr7:2:pelvis	z8p7ua1h2jr7	Pelvis	pelvis	BANK	2	30	scraper	2026-12-02 20:26:56.364
1163	bank:z8p7ua1h2jr7:3:sternum	z8p7ua1h2jr7	Sternum	sternum	BANK	3	60	scraper	2026-12-02 20:26:56.364
1164	bank:z8p7ua1h2jr7:3:septum	z8p7ua1h2jr7	Septum	septum	BANK	3	60	scraper	2026-12-02 20:26:56.364
1165	bank:z8p7ua1h2jr7:3:tarsus	z8p7ua1h2jr7	Tarsus	tarsus	BANK	3	60	scraper	2026-12-02 20:26:56.364
1166	bank:z8p7ua1h2jr7:3:myelin	z8p7ua1h2jr7	Myelin	myelin	BANK	3	60	scraper	2026-12-02 20:26:56.364
1167	bank:z8p7ua1h2jr7:3:sclera	z8p7ua1h2jr7	Sclera	sclera	BANK	3	60	scraper	2026-12-02 20:26:56.364
1168	bank:z8p7ua1h2jr7:3:cervix	z8p7ua1h2jr7	Cervix	cervix	BANK	3	60	scraper	2026-12-02 20:26:56.364
1169	bank:z8p7ua1h2jr7:4:philtrum	z8p7ua1h2jr7	Philtrum	philtrum	BANK	4	85	scraper	2026-12-02 20:26:56.364
1170	bank:z8p7ua1h2jr7:4:incus	z8p7ua1h2jr7	Incus	incus	BANK	4	85	scraper	2026-12-02 20:26:56.364
1171	bank:z8p7ua1h2jr7:4:stapes	z8p7ua1h2jr7	Stapes	stapes	BANK	4	85	scraper	2026-12-02 20:26:56.364
1172	bank:z8p7ua1h2jr7:4:pinna	z8p7ua1h2jr7	Pinna	pinna	BANK	4	85	scraper	2026-12-02 20:26:56.364
1173	bank:z8p7ua1h2jr7:5:labrum	z8p7ua1h2jr7	Labrum	labrum	BANK	5	100	scraper	2026-12-02 20:26:56.364
1174	bank:z8p7ua1h2jr7:5:rachis	z8p7ua1h2jr7	Rachis	rachis	BANK	5	100	scraper	2026-12-02 20:26:56.364
1175	bank:z8p7ua1h2jr7:5:vomer	z8p7ua1h2jr7	Vomer	vomer	BANK	5	100	scraper	2026-12-02 20:26:56.364
1176	bank:z8p7ua1h2jr7:5:styloid	z8p7ua1h2jr7	Styloid	styloid	BANK	5	100	scraper	2026-12-02 20:26:56.364
1177	bank:3o70eabbr6zt:0:pillow	3o70eabbr6zt	Pillow	pillow	BANK	0	10	scraper	2026-12-02 20:26:57.307
1178	bank:3o70eabbr6zt:0:blanket	3o70eabbr6zt	Blanket	blanket	BANK	0	10	scraper	2026-12-02 20:26:57.307
1179	bank:3o70eabbr6zt:1:cotton ball	3o70eabbr6zt	Cotton Ball	cotton ball	BANK	1	15	scraper	2026-12-02 20:26:57.307
1180	bank:3o70eabbr6zt:1:kitten	3o70eabbr6zt	Kitten	kitten	BANK	1	15	scraper	2026-12-02 20:26:57.307
1181	bank:3o70eabbr6zt:1:teddy bear	3o70eabbr6zt	Teddy Bear	teddy bear	BANK	1	15	scraper	2026-12-02 20:26:57.307
1182	bank:3o70eabbr6zt:1:marshmallow	3o70eabbr6zt	Marshmallow	marshmallow	BANK	1	15	scraper	2026-12-02 20:26:57.307
1183	bank:3o70eabbr6zt:1:feather	3o70eabbr6zt	Feather	feather	BANK	1	15	scraper	2026-12-02 20:26:57.307
1184	bank:3o70eabbr6zt:1:cloud	3o70eabbr6zt	Cloud	cloud	BANK	1	15	scraper	2026-12-02 20:26:57.307
1185	bank:3o70eabbr6zt:2:fur	3o70eabbr6zt	Fur	fur	BANK	2	30	scraper	2026-12-02 20:26:57.307
1186	bank:3o70eabbr6zt:2:bread	3o70eabbr6zt	Bread	bread	BANK	2	30	scraper	2026-12-02 20:26:57.307
1187	bank:3o70eabbr6zt:2:velvet	3o70eabbr6zt	Velvet	velvet	BANK	2	30	scraper	2026-12-02 20:26:57.307
1188	bank:3o70eabbr6zt:2:silk	3o70eabbr6zt	Silk	silk	BANK	2	30	scraper	2026-12-02 20:26:57.307
1189	bank:3o70eabbr6zt:2:cashmere	3o70eabbr6zt	Cashmere	cashmere	BANK	2	30	scraper	2026-12-02 20:26:57.307
1190	bank:3o70eabbr6zt:2:butter	3o70eabbr6zt	Butter	butter	BANK	2	30	scraper	2026-12-02 20:26:57.307
1191	bank:3o70eabbr6zt:2:rabbit	3o70eabbr6zt	Rabbit	rabbit	BANK	2	30	scraper	2026-12-02 20:26:57.307
1192	bank:3o70eabbr6zt:3:down feather	3o70eabbr6zt	Down Feather	down feather	BANK	3	60	scraper	2026-12-02 20:26:57.307
1193	bank:3o70eabbr6zt:3:fleece	3o70eabbr6zt	Fleece	fleece	BANK	3	60	scraper	2026-12-02 20:26:57.307
1194	bank:3o70eabbr6zt:3:memory foam	3o70eabbr6zt	Memory Foam	memory foam	BANK	3	60	scraper	2026-12-02 20:26:57.307
1195	bank:3o70eabbr6zt:3:play doh	3o70eabbr6zt	Play-Doh	play doh	BANK	3	60	scraper	2026-12-02 20:26:57.307
1196	bank:3o70eabbr6zt:3:slipper	3o70eabbr6zt	Slipper	slipper	BANK	3	60	scraper	2026-12-02 20:26:57.307
1197	bank:3o70eabbr6zt:3:moss	3o70eabbr6zt	Moss	moss	BANK	3	60	scraper	2026-12-02 20:26:57.307
1198	bank:3o70eabbr6zt:3:tofu	3o70eabbr6zt	Tofu	tofu	BANK	3	60	scraper	2026-12-02 20:26:57.307
1199	bank:3o70eabbr6zt:5:chinchilla	3o70eabbr6zt	Chinchilla	chinchilla	BANK	5	100	scraper	2026-12-02 20:26:57.307
1200	bank:3o70eabbr6zt:5:angora wool	3o70eabbr6zt	Angora Wool	angora wool	BANK	5	100	scraper	2026-12-02 20:26:57.307
1201	bank:3o70eabbr6zt:5:chamois leather	3o70eabbr6zt	Chamois Leather	chamois leather	BANK	5	100	scraper	2026-12-02 20:26:57.307
1202	bank:19u6jh7wfej2:0:pork sausage	19u6jh7wfej2	Pork Sausage	pork sausage	BANK	0	10	scraper	2026-12-02 20:26:58.234
1203	bank:19u6jh7wfej2:0:bratwurst	19u6jh7wfej2	Bratwurst	bratwurst	BANK	0	10	scraper	2026-12-02 20:26:58.234
1204	bank:19u6jh7wfej2:0:italian sausage	19u6jh7wfej2	Italian Sausage	italian sausage	BANK	0	10	scraper	2026-12-02 20:26:58.234
1205	bank:19u6jh7wfej2:0:chorizo	19u6jh7wfej2	Chorizo	chorizo	BANK	0	10	scraper	2026-12-02 20:26:58.234
1206	bank:19u6jh7wfej2:0:breakfast sausage	19u6jh7wfej2	Breakfast Sausage	breakfast sausage	BANK	0	10	scraper	2026-12-02 20:26:58.234
1207	bank:19u6jh7wfej2:0:hot dog	19u6jh7wfej2	Hot Dog	hot dog	BANK	0	10	scraper	2026-12-02 20:26:58.234
1208	bank:19u6jh7wfej2:0:fresh pork sausage	19u6jh7wfej2	Fresh Pork Sausage	fresh pork sausage	BANK	0	10	scraper	2026-12-02 20:26:58.234
1209	bank:19u6jh7wfej2:1:knackwurst	19u6jh7wfej2	Knackwurst	knackwurst	BANK	1	15	scraper	2026-12-02 20:26:58.234
1210	bank:19u6jh7wfej2:1:andouille	19u6jh7wfej2	Andouille	andouille	BANK	1	15	scraper	2026-12-02 20:26:58.234
1211	bank:19u6jh7wfej2:1:boudin blanc	19u6jh7wfej2	Boudin Blanc	boudin blanc	BANK	1	15	scraper	2026-12-02 20:26:58.234
1212	bank:19u6jh7wfej2:1:linguica	19u6jh7wfej2	Linguiça	linguica	BANK	1	15	scraper	2026-12-02 20:26:58.234
1213	bank:19u6jh7wfej2:1:kielbasa	19u6jh7wfej2	Kielbasa	kielbasa	BANK	1	15	scraper	2026-12-02 20:26:58.234
1214	bank:19u6jh7wfej2:1:mettwurst	19u6jh7wfej2	Mettwurst	mettwurst	BANK	1	15	scraper	2026-12-02 20:26:58.234
1215	bank:19u6jh7wfej2:1:weisswurst	19u6jh7wfej2	Weisswurst	weisswurst	BANK	1	15	scraper	2026-12-02 20:26:58.234
1216	bank:19u6jh7wfej2:1:cumberland sausage	19u6jh7wfej2	Cumberland Sausage	cumberland sausage	BANK	1	15	scraper	2026-12-02 20:26:58.234
1217	bank:19u6jh7wfej2:1:pork link	19u6jh7wfej2	Pork Link	pork link	BANK	1	15	scraper	2026-12-02 20:26:58.234
1218	bank:19u6jh7wfej2:2:cotechino	19u6jh7wfej2	Cotechino	cotechino	BANK	2	30	scraper	2026-12-02 20:26:58.234
1219	bank:19u6jh7wfej2:2:mortadella	19u6jh7wfej2	Mortadella	mortadella	BANK	2	30	scraper	2026-12-02 20:26:58.234
1220	bank:19u6jh7wfej2:2:salami	19u6jh7wfej2	Salami	salami	BANK	2	30	scraper	2026-12-02 20:26:58.234
1221	bank:19u6jh7wfej2:2:pepperoni	19u6jh7wfej2	Pepperoni	pepperoni	BANK	2	30	scraper	2026-12-02 20:26:58.234
1222	bank:19u6jh7wfej2:2:soppressata	19u6jh7wfej2	Soppressata	soppressata	BANK	2	30	scraper	2026-12-02 20:26:58.234
1223	bank:19u6jh7wfej2:2:bierwurst	19u6jh7wfej2	Bierwurst	bierwurst	BANK	2	30	scraper	2026-12-02 20:26:58.234
1224	bank:19u6jh7wfej2:2:bockwurst	19u6jh7wfej2	Bockwurst	bockwurst	BANK	2	30	scraper	2026-12-02 20:26:58.234
1225	bank:19u6jh7wfej2:2:thuringer	19u6jh7wfej2	Thuringer	thuringer	BANK	2	30	scraper	2026-12-02 20:26:58.234
1226	bank:19u6jh7wfej2:2:saucisson sec	19u6jh7wfej2	Saucisson Sec	saucisson sec	BANK	2	30	scraper	2026-12-02 20:26:58.234
1227	bank:19u6jh7wfej2:2:landjaeger	19u6jh7wfej2	Landjaeger	landjaeger	BANK	2	30	scraper	2026-12-02 20:26:58.234
1228	bank:19u6jh7wfej2:3:lomo embuchado	19u6jh7wfej2	Lomo Embuchado	lomo embuchado	BANK	3	60	scraper	2026-12-02 20:26:58.234
1229	bank:19u6jh7wfej2:3:basturma sausage	19u6jh7wfej2	Basturma Sausage	basturma sausage	BANK	3	60	scraper	2026-12-02 20:26:58.234
1230	bank:19u6jh7wfej2:3:morisqueta sausage	19u6jh7wfej2	Morisqueta Sausage	morisqueta sausage	BANK	3	60	scraper	2026-12-02 20:26:58.234
1231	bank:19u6jh7wfej2:3:sausage roll filling	19u6jh7wfej2	Sausage Roll Filling	sausage roll filling	BANK	3	60	scraper	2026-12-02 20:26:58.234
1232	bank:19u6jh7wfej2:3:krakowska	19u6jh7wfej2	Krakowska	krakowska	BANK	3	60	scraper	2026-12-02 20:26:58.234
1233	bank:19u6jh7wfej2:3:kabanos	19u6jh7wfej2	Kabanos	kabanos	BANK	3	60	scraper	2026-12-02 20:26:58.234
1234	bank:19u6jh7wfej2:3:kransky	19u6jh7wfej2	Kransky	kransky	BANK	3	60	scraper	2026-12-02 20:26:58.234
1235	bank:19u6jh7wfej2:3:devon	19u6jh7wfej2	Devon	devon	BANK	3	60	scraper	2026-12-02 20:26:58.234
1236	bank:19u6jh7wfej2:3:strasbourg sausage	19u6jh7wfej2	Strasbourg Sausage	strasbourg sausage	BANK	3	60	scraper	2026-12-02 20:26:58.234
1237	bank:19u6jh7wfej2:3:jambon persille sausage	19u6jh7wfej2	Jambon Persille Sausage	jambon persille sausage	BANK	3	60	scraper	2026-12-02 20:26:58.234
1238	bank:19u6jh7wfej2:4:morcella	19u6jh7wfej2	Morcella	morcella	BANK	4	85	scraper	2026-12-02 20:26:58.234
1239	bank:19u6jh7wfej2:4:morcela	19u6jh7wfej2	Morcela	morcela	BANK	4	85	scraper	2026-12-02 20:26:58.234
1240	bank:19u6jh7wfej2:4:bavarian liver sausage	19u6jh7wfej2	Bavarian Liver Sausage	bavarian liver sausage	BANK	4	85	scraper	2026-12-02 20:26:58.234
1241	bank:19u6jh7wfej2:4:pfalzer leberwurst	19u6jh7wfej2	Pfälzer Leberwurst	pfalzer leberwurst	BANK	4	85	scraper	2026-12-02 20:26:58.234
1242	bank:19u6jh7wfej2:4:grovkorv	19u6jh7wfej2	Grovkorv	grovkorv	BANK	4	85	scraper	2026-12-02 20:26:58.234
1243	bank:19u6jh7wfej2:4:fegato sausage	19u6jh7wfej2	Fegato Sausage	fegato sausage	BANK	4	85	scraper	2026-12-02 20:26:58.234
1244	bank:19u6jh7wfej2:4:finocchiona	19u6jh7wfej2	Finocchiona	finocchiona	BANK	4	85	scraper	2026-12-02 20:26:58.234
1245	bank:19u6jh7wfej2:4:guanciale sausage	19u6jh7wfej2	Guanciale Sausage	guanciale sausage	BANK	4	85	scraper	2026-12-02 20:26:58.234
1246	bank:19u6jh7wfej2:4:pork and fennel sausage	19u6jh7wfej2	Pork And Fennel Sausage	pork and fennel sausage	BANK	4	85	scraper	2026-12-02 20:26:58.234
1247	bank:19u6jh7wfej2:4:pork and apple sausage	19u6jh7wfej2	Pork And Apple Sausage	pork and apple sausage	BANK	4	85	scraper	2026-12-02 20:26:58.234
1248	bank:19u6jh7wfej2:5:bregenwurst	19u6jh7wfej2	Bregenwurst	bregenwurst	BANK	5	100	scraper	2026-12-02 20:26:58.234
1249	bank:19u6jh7wfej2:5:pinkel	19u6jh7wfej2	Pinkel	pinkel	BANK	5	100	scraper	2026-12-02 20:26:58.234
1250	bank:19u6jh7wfej2:5:knipp	19u6jh7wfej2	Knipp	knipp	BANK	5	100	scraper	2026-12-02 20:26:58.234
1251	bank:19u6jh7wfej2:5:ciauscolo	19u6jh7wfej2	Ciauscolo	ciauscolo	BANK	5	100	scraper	2026-12-02 20:26:58.234
1252	bank:19u6jh7wfej2:5:morcon	19u6jh7wfej2	Morcón	morcon	BANK	5	100	scraper	2026-12-02 20:26:58.234
1253	bank:19u6jh7wfej2:5:saucisson brioche	19u6jh7wfej2	Saucisson Brioché	saucisson brioche	BANK	5	100	scraper	2026-12-02 20:26:58.234
1254	bank:19u6jh7wfej2:5:saucisson de lyon	19u6jh7wfej2	Saucisson de Lyon	saucisson de lyon	BANK	5	100	scraper	2026-12-02 20:26:58.234
1255	bank:19u6jh7wfej2:5:saucisse au marc	19u6jh7wfej2	Saucisse Au Marc	saucisse au marc	BANK	5	100	scraper	2026-12-02 20:26:58.234
1256	bank:34r8yt2arp32:0:brazil	34r8yt2arp32	Brazil	brazil	BANK	0	10	scraper	2026-12-02 20:26:59.21
1257	bank:34r8yt2arp32:0:germany	34r8yt2arp32	Germany	germany	BANK	0	10	scraper	2026-12-02 20:26:59.21
1258	bank:34r8yt2arp32:0:argentina	34r8yt2arp32	Argentina	argentina	BANK	0	10	scraper	2026-12-02 20:26:59.21
1259	bank:34r8yt2arp32:0:france	34r8yt2arp32	France	france	BANK	0	10	scraper	2026-12-02 20:26:59.21
1260	bank:34r8yt2arp32:0:italy	34r8yt2arp32	Italy	italy	BANK	0	10	scraper	2026-12-02 20:26:59.21
1261	bank:34r8yt2arp32:0:spain	34r8yt2arp32	Spain	spain	BANK	0	10	scraper	2026-12-02 20:26:59.21
1262	bank:34r8yt2arp32:0:england	34r8yt2arp32	England	england	BANK	0	10	scraper	2026-12-02 20:26:59.21
1263	bank:34r8yt2arp32:0:lionel messi	34r8yt2arp32	Lionel Messi	lionel messi	BANK	0	10	scraper	2026-12-02 20:26:59.21
1264	bank:34r8yt2arp32:0:pele	34r8yt2arp32	Pelé	pele	BANK	0	10	scraper	2026-12-02 20:26:59.21
1265	bank:34r8yt2arp32:0:diego maradona	34r8yt2arp32	Diego Maradona	diego maradona	BANK	0	10	scraper	2026-12-02 20:26:59.21
1266	bank:34r8yt2arp32:1:uruguay	34r8yt2arp32	Uruguay	uruguay	BANK	1	15	scraper	2026-12-02 20:26:59.21
1267	bank:34r8yt2arp32:1:united states	34r8yt2arp32	United States	united states	BANK	1	15	scraper	2026-12-02 20:26:59.21
1268	bank:34r8yt2arp32:1:kylian mbappe	34r8yt2arp32	Kylian Mbappé	kylian mbappe	BANK	1	15	scraper	2026-12-02 20:26:59.21
1269	bank:34r8yt2arp32:1:zinedine zidane	34r8yt2arp32	Zinedine Zidane	zinedine zidane	BANK	1	15	scraper	2026-12-02 20:26:59.21
1270	bank:34r8yt2arp32:1:ronaldo nazario	34r8yt2arp32	Ronaldo Nazário	ronaldo nazario	BANK	1	15	scraper	2026-12-02 20:26:59.21
1271	bank:34r8yt2arp32:1:ronaldinho	34r8yt2arp32	Ronaldinho	ronaldinho	BANK	1	15	scraper	2026-12-02 20:26:59.21
1272	bank:34r8yt2arp32:1:megan rapinoe	34r8yt2arp32	Megan Rapinoe	megan rapinoe	BANK	1	15	scraper	2026-12-02 20:26:59.21
1273	bank:34r8yt2arp32:1:alex morgan	34r8yt2arp32	Alex Morgan	alex morgan	BANK	1	15	scraper	2026-12-02 20:26:59.21
1274	bank:34r8yt2arp32:1:mia hamm	34r8yt2arp32	Mia Hamm	mia hamm	BANK	1	15	scraper	2026-12-02 20:26:59.21
1275	bank:34r8yt2arp32:1:bobby moore	34r8yt2arp32	Bobby Moore	bobby moore	BANK	1	15	scraper	2026-12-02 20:26:59.21
1276	bank:34r8yt2arp32:2:kaka	34r8yt2arp32	Kaká	kaka	BANK	2	30	scraper	2026-12-02 20:26:59.21
1277	bank:34r8yt2arp32:2:cafu	34r8yt2arp32	Cafu	cafu	BANK	2	30	scraper	2026-12-02 20:26:59.21
1278	bank:34r8yt2arp32:2:roberto carlos	34r8yt2arp32	Roberto Carlos	roberto carlos	BANK	2	30	scraper	2026-12-02 20:26:59.21
1279	bank:34r8yt2arp32:2:rivaldo	34r8yt2arp32	Rivaldo	rivaldo	BANK	2	30	scraper	2026-12-02 20:26:59.21
1280	bank:34r8yt2arp32:2:romario	34r8yt2arp32	Romário	romario	BANK	2	30	scraper	2026-12-02 20:26:59.21
1281	bank:34r8yt2arp32:2:xavi	34r8yt2arp32	Xavi	xavi	BANK	2	30	scraper	2026-12-02 20:26:59.21
1282	bank:34r8yt2arp32:2:iker casillas	34r8yt2arp32	Iker Casillas	iker casillas	BANK	2	30	scraper	2026-12-02 20:26:59.21
1283	bank:34r8yt2arp32:2:sergio ramos	34r8yt2arp32	Sergio Ramos	sergio ramos	BANK	2	30	scraper	2026-12-02 20:26:59.21
1284	bank:34r8yt2arp32:2:carles puyol	34r8yt2arp32	Carles Puyol	carles puyol	BANK	2	30	scraper	2026-12-02 20:26:59.21
1285	bank:34r8yt2arp32:2:fernando torres	34r8yt2arp32	Fernando Torres	fernando torres	BANK	2	30	scraper	2026-12-02 20:26:59.21
1286	bank:34r8yt2arp32:3:alessandro del piero	34r8yt2arp32	Alessandro Del Piero	alessandro del piero	BANK	3	60	scraper	2026-12-02 20:26:59.21
1287	bank:34r8yt2arp32:3:julian alvarez	34r8yt2arp32	Julián Álvarez	julian alvarez	BANK	3	60	scraper	2026-12-02 20:26:59.21
1288	bank:34r8yt2arp32:3:dino zoff	34r8yt2arp32	Dino Zoff	dino zoff	BANK	3	60	scraper	2026-12-02 20:26:59.21
1289	bank:34r8yt2arp32:3:norway	34r8yt2arp32	Norway	norway	BANK	3	60	scraper	2026-12-02 20:26:59.21
1290	bank:34r8yt2arp32:3:japan	34r8yt2arp32	Japan	japan	BANK	3	60	scraper	2026-12-02 20:26:59.21
1291	bank:34r8yt2arp32:3:sergio busquets	34r8yt2arp32	Sergio Busquets	sergio busquets	BANK	3	60	scraper	2026-12-02 20:26:59.21
1292	bank:34r8yt2arp32:3:xabi alonso	34r8yt2arp32	Xabi Alonso	xabi alonso	BANK	3	60	scraper	2026-12-02 20:26:59.21
1293	bank:34r8yt2arp32:3:cesc fabregas	34r8yt2arp32	Cesc Fàbregas	cesc fabregas	BANK	3	60	scraper	2026-12-02 20:26:59.21
1294	bank:34r8yt2arp32:3:david silva	34r8yt2arp32	David Silva	david silva	BANK	3	60	scraper	2026-12-02 20:26:59.21
1295	bank:34r8yt2arp32:3:raphael varane	34r8yt2arp32	Raphaël Varane	raphael varane	BANK	3	60	scraper	2026-12-02 20:26:59.21
1296	bank:34r8yt2arp32:4:jairzinho	34r8yt2arp32	Jairzinho	jairzinho	BANK	4	85	scraper	2026-12-02 20:26:59.21
1297	bank:34r8yt2arp32:4:nobby stiles	34r8yt2arp32	Nobby Stiles	nobby stiles	BANK	4	85	scraper	2026-12-02 20:26:59.21
1298	bank:34r8yt2arp32:4:jack charlton	34r8yt2arp32	Jack Charlton	jack charlton	BANK	4	85	scraper	2026-12-02 20:26:59.21
1299	bank:34r8yt2arp32:4:homare sawa	34r8yt2arp32	Homare Sawa	homare sawa	BANK	4	85	scraper	2026-12-02 20:26:59.21
1300	bank:34r8yt2arp32:4:birgit prinz	34r8yt2arp32	Birgit Prinz	birgit prinz	BANK	4	85	scraper	2026-12-02 20:26:59.21
1301	bank:34r8yt2arp32:4:rose lavelle	34r8yt2arp32	Rose Lavelle	rose lavelle	BANK	4	85	scraper	2026-12-02 20:26:59.21
1302	bank:34r8yt2arp32:4:emmanuel petit	34r8yt2arp32	Emmanuel Petit	emmanuel petit	BANK	4	85	scraper	2026-12-02 20:26:59.21
1303	bank:34r8yt2arp32:4:laurent blanc	34r8yt2arp32	Laurent Blanc	laurent blanc	BANK	4	85	scraper	2026-12-02 20:26:59.21
1304	bank:34r8yt2arp32:4:david trezeguet	34r8yt2arp32	David Trezeguet	david trezeguet	BANK	4	85	scraper	2026-12-02 20:26:59.21
1305	bank:34r8yt2arp32:4:youri djorkaeff	34r8yt2arp32	Youri Djorkaeff	youri djorkaeff	BANK	4	85	scraper	2026-12-02 20:26:59.21
1306	bank:34r8yt2arp32:5:tostao	34r8yt2arp32	Tostão	tostao	BANK	5	100	scraper	2026-12-02 20:26:59.21
1307	bank:34r8yt2arp32:5:sepp maier	34r8yt2arp32	Sepp Maier	sepp maier	BANK	5	100	scraper	2026-12-02 20:26:59.21
1308	bank:34r8yt2arp32:5:jorge burruchaga	34r8yt2arp32	Jorge Burruchaga	jorge burruchaga	BANK	5	100	scraper	2026-12-02 20:26:59.21
1309	bank:34r8yt2arp32:5:jose nasazzi	34r8yt2arp32	José Nasazzi	jose nasazzi	BANK	5	100	scraper	2026-12-02 20:26:59.21
1310	bank:34r8yt2arp32:5:obdulio varela	34r8yt2arp32	Obdulio Varela	obdulio varela	BANK	5	100	scraper	2026-12-02 20:26:59.21
1311	bank:34r8yt2arp32:5:silvio piola	34r8yt2arp32	Silvio Piola	silvio piola	BANK	5	100	scraper	2026-12-02 20:26:59.21
1312	bank:34r8yt2arp32:5:gerson	34r8yt2arp32	Gérson	gerson	BANK	5	100	scraper	2026-12-02 20:26:59.21
1313	bank:34r8yt2arp32:5:hector castro	34r8yt2arp32	Héctor Castro	hector castro	BANK	5	100	scraper	2026-12-02 20:26:59.21
1314	bank:35cykg4oy52f:0:mickey mouse	35cykg4oy52f	Mickey Mouse	mickey mouse	BANK	0	10	scraper	2026-12-02 20:27:00.102
1315	bank:35cykg4oy52f:0:minnie mouse	35cykg4oy52f	Minnie Mouse	minnie mouse	BANK	0	10	scraper	2026-12-02 20:27:00.102
1316	bank:35cykg4oy52f:0:jerry	35cykg4oy52f	Jerry	jerry	BANK	0	10	scraper	2026-12-02 20:27:00.102
1317	bank:35cykg4oy52f:1:remy	35cykg4oy52f	Remy	remy	BANK	1	15	scraper	2026-12-02 20:27:00.102
1318	bank:35cykg4oy52f:1:stuart little	35cykg4oy52f	Stuart Little	stuart little	BANK	1	15	scraper	2026-12-02 20:27:00.102
1319	bank:35cykg4oy52f:2:speedy gonzales	35cykg4oy52f	Speedy Gonzales	speedy gonzales	BANK	2	30	scraper	2026-12-02 20:27:00.102
1320	bank:35cykg4oy52f:2:splinter	35cykg4oy52f	Splinter	splinter	BANK	2	30	scraper	2026-12-02 20:27:00.102
1321	bank:35cykg4oy52f:2:mighty mouse	35cykg4oy52f	Mighty Mouse	mighty mouse	BANK	2	30	scraper	2026-12-02 20:27:00.102
1322	bank:35cykg4oy52f:2:fievel mousekewitz	35cykg4oy52f	Fievel Mousekewitz	fievel mousekewitz	BANK	2	30	scraper	2026-12-02 20:27:00.102
1323	bank:35cykg4oy52f:2:templeton	35cykg4oy52f	Templeton	templeton	BANK	2	30	scraper	2026-12-02 20:27:00.102
1324	bank:35cykg4oy52f:2:scabbers	35cykg4oy52f	Scabbers	scabbers	BANK	2	30	scraper	2026-12-02 20:27:00.102
1325	bank:35cykg4oy52f:2:despereaux	35cykg4oy52f	Despereaux	despereaux	BANK	2	30	scraper	2026-12-02 20:27:00.102
1326	bank:35cykg4oy52f:2:danger mouse	35cykg4oy52f	Danger Mouse	danger mouse	BANK	2	30	scraper	2026-12-02 20:27:00.102
1327	bank:35cykg4oy52f:2:gus	35cykg4oy52f	Gus	gus	BANK	2	30	scraper	2026-12-02 20:27:00.102
1328	bank:35cykg4oy52f:2:mr jingles	35cykg4oy52f	Mr. Jingles	mr jingles	BANK	2	30	scraper	2026-12-02 20:27:00.102
1329	bank:35cykg4oy52f:3:the brain	35cykg4oy52f	The Brain	the brain	BANK	3	60	scraper	2026-12-02 20:27:00.102
1330	bank:35cykg4oy52f:3:bernard and bianca	35cykg4oy52f	Bernard and Bianca	bernard and bianca	BANK	3	60	scraper	2026-12-02 20:27:00.102
1331	bank:35cykg4oy52f:3:mrs frisby	35cykg4oy52f	Mrs. Frisby	mrs frisby	BANK	3	60	scraper	2026-12-02 20:27:00.102
1332	bank:35cykg4oy52f:3:nicodemus	35cykg4oy52f	Nicodemus	nicodemus	BANK	3	60	scraper	2026-12-02 20:27:00.102
1333	bank:35cykg4oy52f:4:basil of baker street	35cykg4oy52f	Basil of Baker Street	basil of baker street	BANK	4	85	scraper	2026-12-02 20:27:00.102
1334	bank:35cykg4oy52f:4:rizzo the rat	35cykg4oy52f	Rizzo the Rat	rizzo the rat	BANK	4	85	scraper	2026-12-02 20:27:00.102
1335	bank:35cykg4oy52f:4:angelina ballerina	35cykg4oy52f	Angelina Ballerina	angelina ballerina	BANK	4	85	scraper	2026-12-02 20:27:00.102
1336	bank:35cykg4oy52f:5:reepicheep	35cykg4oy52f	Reepicheep	reepicheep	BANK	5	100	scraper	2026-12-02 20:27:00.102
1337	bank:35cykg4oy52f:5:professor ratigan	35cykg4oy52f	Professor Ratigan	professor ratigan	BANK	5	100	scraper	2026-12-02 20:27:00.102
1338	bank:b11eaec2965a:0:mold	b11eaec2965a	Mold	mold	BANK	0	10	scraper	2026-12-02 20:27:01.123
1339	bank:b11eaec2965a:0:broken window	b11eaec2965a	Broken Window	broken window	BANK	0	10	scraper	2026-12-02 20:27:01.123
1340	bank:b11eaec2965a:0:drafts	b11eaec2965a	Drafts	drafts	BANK	0	10	scraper	2026-12-02 20:27:01.123
1341	bank:b11eaec2965a:0:peeling paint	b11eaec2965a	Peeling Paint	peeling paint	BANK	0	10	scraper	2026-12-02 20:27:01.123
1342	bank:b11eaec2965a:0:clogged gutter	b11eaec2965a	Clogged Gutter	clogged gutter	BANK	0	10	scraper	2026-12-02 20:27:01.123
1343	bank:b11eaec2965a:0:leaking tap	b11eaec2965a	Leaking Tap	leaking tap	BANK	0	10	scraper	2026-12-02 20:27:01.123
1344	bank:b11eaec2965a:0:clogged toilet	b11eaec2965a	Clogged Toilet	clogged toilet	BANK	0	10	scraper	2026-12-02 20:27:01.123
1345	bank:b11eaec2965a:0:clogged sink	b11eaec2965a	Clogged Sink	clogged sink	BANK	0	10	scraper	2026-12-02 20:27:01.123
1346	bank:b11eaec2965a:0:window condensation	b11eaec2965a	Window Condensation	window condensation	BANK	0	10	scraper	2026-12-02 20:27:01.123
1347	bank:b11eaec2965a:0:loose doorknob	b11eaec2965a	Loose Doorknob	loose doorknob	BANK	0	10	scraper	2026-12-02 20:27:01.123
1348	bank:b11eaec2965a:1:roof leak	b11eaec2965a	Roof Leak	roof leak	BANK	1	15	scraper	2026-12-02 20:27:01.123
1349	bank:b11eaec2965a:1:burst pipe	b11eaec2965a	Burst Pipe	burst pipe	BANK	1	15	scraper	2026-12-02 20:27:01.123
1350	bank:b11eaec2965a:1:termites	b11eaec2965a	Termites	termites	BANK	1	15	scraper	2026-12-02 20:27:01.123
1351	bank:b11eaec2965a:1:water damage	b11eaec2965a	Water Damage	water damage	BANK	1	15	scraper	2026-12-02 20:27:01.123
1352	bank:b11eaec2965a:1:power outage	b11eaec2965a	Power Outage	power outage	BANK	1	15	scraper	2026-12-02 20:27:01.123
1353	bank:b11eaec2965a:1:clogged drain	b11eaec2965a	Clogged Drain	clogged drain	BANK	1	15	scraper	2026-12-02 20:27:01.123
1354	bank:b11eaec2965a:1:cracked wall	b11eaec2965a	Cracked Wall	cracked wall	BANK	1	15	scraper	2026-12-02 20:27:01.123
1355	bank:b11eaec2965a:1:damp	b11eaec2965a	Damp	damp	BANK	1	15	scraper	2026-12-02 20:27:01.123
1356	bank:b11eaec2965a:1:roof damage	b11eaec2965a	Roof Damage	roof damage	BANK	1	15	scraper	2026-12-02 20:27:01.123
1357	bank:b11eaec2965a:1:missing roof shingles	b11eaec2965a	Missing Roof Shingles	missing roof shingles	BANK	1	15	scraper	2026-12-02 20:27:01.123
1358	bank:b11eaec2965a:2:no heating	b11eaec2965a	No Heating	no heating	BANK	2	30	scraper	2026-12-02 20:27:01.123
1359	bank:b11eaec2965a:2:bad wiring	b11eaec2965a	Bad Wiring	bad wiring	BANK	2	30	scraper	2026-12-02 20:27:01.123
1360	bank:b11eaec2965a:2:loose roof tile	b11eaec2965a	Loose Roof Tile	loose roof tile	BANK	2	30	scraper	2026-12-02 20:27:01.123
1361	bank:b11eaec2965a:2:missing roof tile	b11eaec2965a	Missing Roof Tile	missing roof tile	BANK	2	30	scraper	2026-12-02 20:27:01.123
1362	bank:b11eaec2965a:2:cracked roof tile	b11eaec2965a	Cracked Roof Tile	cracked roof tile	BANK	2	30	scraper	2026-12-02 20:27:01.123
1363	bank:b11eaec2965a:2:curling shingles	b11eaec2965a	Curling Shingles	curling shingles	BANK	2	30	scraper	2026-12-02 20:27:01.123
1364	bank:b11eaec2965a:2:sagging roof	b11eaec2965a	Sagging Roof	sagging roof	BANK	2	30	scraper	2026-12-02 20:27:01.123
1365	bank:b11eaec2965a:2:roof rot	b11eaec2965a	Roof Rot	roof rot	BANK	2	30	scraper	2026-12-02 20:27:01.123
1366	bank:b11eaec2965a:2:attic leak	b11eaec2965a	Attic Leak	attic leak	BANK	2	30	scraper	2026-12-02 20:27:01.123
1367	bank:b11eaec2965a:2:roof flashing leak	b11eaec2965a	Roof Flashing Leak	roof flashing leak	BANK	2	30	scraper	2026-12-02 20:27:01.123
1368	bank:b11eaec2965a:3:shingle granule loss	b11eaec2965a	Shingle Granule Loss	shingle granule loss	BANK	3	60	scraper	2026-12-02 20:27:01.123
1369	bank:b11eaec2965a:3:shingle blistering	b11eaec2965a	Shingle Blistering	shingle blistering	BANK	3	60	scraper	2026-12-02 20:27:01.123
1370	bank:b11eaec2965a:3:roof deck damage	b11eaec2965a	Roof Deck Damage	roof deck damage	BANK	3	60	scraper	2026-12-02 20:27:01.123
1371	bank:b11eaec2965a:3:roof sheathing rot	b11eaec2965a	Roof Sheathing Rot	roof sheathing rot	BANK	3	60	scraper	2026-12-02 20:27:01.123
1372	bank:b11eaec2965a:3:loose flashing	b11eaec2965a	Loose Flashing	loose flashing	BANK	3	60	scraper	2026-12-02 20:27:01.123
1373	bank:b11eaec2965a:3:chimney flashing leak	b11eaec2965a	Chimney Flashing Leak	chimney flashing leak	BANK	3	60	scraper	2026-12-02 20:27:01.123
1374	bank:b11eaec2965a:3:mortar failure	b11eaec2965a	Mortar Failure	mortar failure	BANK	3	60	scraper	2026-12-02 20:27:01.123
1375	bank:b11eaec2965a:3:leaning chimney	b11eaec2965a	Leaning Chimney	leaning chimney	BANK	3	60	scraper	2026-12-02 20:27:01.123
1376	bank:b11eaec2965a:3:brick spalling	b11eaec2965a	Brick Spalling	brick spalling	BANK	3	60	scraper	2026-12-02 20:27:01.123
1377	bank:b11eaec2965a:3:blocked flue	b11eaec2965a	Blocked Flue	blocked flue	BANK	3	60	scraper	2026-12-02 20:27:01.123
1378	bank:b11eaec2965a:5:chimney liner damage	b11eaec2965a	Chimney Liner Damage	chimney liner damage	BANK	5	100	scraper	2026-12-02 20:27:01.123
1379	bank:b11eaec2965a:5:copper pipe pinhole	b11eaec2965a	Copper Pipe Pinhole	copper pipe pinhole	BANK	5	100	scraper	2026-12-02 20:27:01.123
1380	bank:b11eaec2965a:5:efflorescence	b11eaec2965a	Efflorescence	efflorescence	BANK	5	100	scraper	2026-12-02 20:27:01.123
1381	bank:b11eaec2965a:5:attic frost	b11eaec2965a	Attic Frost	attic frost	BANK	5	100	scraper	2026-12-02 20:27:01.123
1382	bank:b11eaec2965a:5:powderpost beetles	b11eaec2965a	Powderpost Beetles	powderpost beetles	BANK	5	100	scraper	2026-12-02 20:27:01.123
1383	bank:b11eaec2965a:5:tape joint crack	b11eaec2965a	Tape Joint Crack	tape joint crack	BANK	5	100	scraper	2026-12-02 20:27:01.123
1384	bank:b11eaec2965a:5:nail pops	b11eaec2965a	Nail Pops	nail pops	BANK	5	100	scraper	2026-12-02 20:27:01.123
1385	bank:39ea7n193y5o:0:slam dunk	39ea7n193y5o	Slam Dunk	slam dunk	BANK	0	10	scraper	2026-12-02 20:28:10.893
1386	bank:39ea7n193y5o:0:kickflip	39ea7n193y5o	Kickflip	kickflip	BANK	0	10	scraper	2026-12-02 20:28:10.893
1387	bank:39ea7n193y5o:0:backflip	39ea7n193y5o	Backflip	backflip	BANK	0	10	scraper	2026-12-02 20:28:10.893
1388	bank:39ea7n193y5o:0:ollie	39ea7n193y5o	Ollie	ollie	BANK	0	10	scraper	2026-12-02 20:28:10.893
1389	bank:39ea7n193y5o:0:touchdown	39ea7n193y5o	Touchdown	touchdown	BANK	0	10	scraper	2026-12-02 20:28:10.893
1390	bank:39ea7n193y5o:0:home run	39ea7n193y5o	Home Run	home run	BANK	0	10	scraper	2026-12-02 20:28:10.893
1391	bank:39ea7n193y5o:1:crossover	39ea7n193y5o	Crossover	crossover	BANK	1	15	scraper	2026-12-02 20:28:10.893
1392	bank:39ea7n193y5o:1:alley oop	39ea7n193y5o	Alley-Oop	alley oop	BANK	1	15	scraper	2026-12-02 20:28:10.893
1393	bank:39ea7n193y5o:1:hat trick	39ea7n193y5o	Hat Trick	hat trick	BANK	1	15	scraper	2026-12-02 20:28:10.893
1394	bank:39ea7n193y5o:1:bicycle kick	39ea7n193y5o	Bicycle Kick	bicycle kick	BANK	1	15	scraper	2026-12-02 20:28:10.893
1395	bank:39ea7n193y5o:1:ace	39ea7n193y5o	Ace	ace	BANK	1	15	scraper	2026-12-02 20:28:10.893
1396	bank:39ea7n193y5o:1:hail mary	39ea7n193y5o	Hail Mary	hail mary	BANK	1	15	scraper	2026-12-02 20:28:10.893
1397	bank:39ea7n193y5o:1:spin move	39ea7n193y5o	Spin Move	spin move	BANK	1	15	scraper	2026-12-02 20:28:10.893
1398	bank:39ea7n193y5o:1:juke	39ea7n193y5o	Juke	juke	BANK	1	15	scraper	2026-12-02 20:28:10.893
1399	bank:39ea7n193y5o:1:stiff arm	39ea7n193y5o	Stiff Arm	stiff arm	BANK	1	15	scraper	2026-12-02 20:28:10.893
1400	bank:39ea7n193y5o:1:hurdle	39ea7n193y5o	Hurdle	hurdle	BANK	1	15	scraper	2026-12-02 20:28:10.893
1401	bank:39ea7n193y5o:2:rabona	39ea7n193y5o	Rabona	rabona	BANK	2	30	scraper	2026-12-02 20:28:10.893
1402	bank:39ea7n193y5o:2:elastico	39ea7n193y5o	Elastico	elastico	BANK	2	30	scraper	2026-12-02 20:28:10.893
1403	bank:39ea7n193y5o:2:cruyff turn	39ea7n193y5o	Cruyff Turn	cruyff turn	BANK	2	30	scraper	2026-12-02 20:28:10.893
1404	bank:39ea7n193y5o:2:maradona turn	39ea7n193y5o	Maradona Turn	maradona turn	BANK	2	30	scraper	2026-12-02 20:28:10.893
1405	bank:39ea7n193y5o:2:step over	39ea7n193y5o	Step-Over	step over	BANK	2	30	scraper	2026-12-02 20:28:10.893
1406	bank:39ea7n193y5o:2:seal dribble	39ea7n193y5o	Seal Dribble	seal dribble	BANK	2	30	scraper	2026-12-02 20:28:10.893
1407	bank:39ea7n193y5o:2:sombrero flick	39ea7n193y5o	Sombrero Flick	sombrero flick	BANK	2	30	scraper	2026-12-02 20:28:10.893
1408	bank:39ea7n193y5o:2:scorpion kick	39ea7n193y5o	Scorpion Kick	scorpion kick	BANK	2	30	scraper	2026-12-02 20:28:10.893
1409	bank:39ea7n193y5o:2:diving header	39ea7n193y5o	Diving Header	diving header	BANK	2	30	scraper	2026-12-02 20:28:10.893
1410	bank:39ea7n193y5o:2:backheel	39ea7n193y5o	Backheel	backheel	BANK	2	30	scraper	2026-12-02 20:28:10.893
1411	bank:39ea7n193y5o:3:panenka	39ea7n193y5o	Panenka	panenka	BANK	3	60	scraper	2026-12-02 20:28:10.893
1412	bank:39ea7n193y5o:3:philly shell	39ea7n193y5o	Philly Shell	philly shell	BANK	3	60	scraper	2026-12-02 20:28:10.893
1413	bank:39ea7n193y5o:3:peek a boo	39ea7n193y5o	Peek-a-Boo	peek a boo	BANK	3	60	scraper	2026-12-02 20:28:10.893
1414	bank:39ea7n193y5o:3:shoulder roll	39ea7n193y5o	Shoulder Roll	shoulder roll	BANK	3	60	scraper	2026-12-02 20:28:10.893
1415	bank:39ea7n193y5o:3:bolo punch	39ea7n193y5o	Bolo Punch	bolo punch	BANK	3	60	scraper	2026-12-02 20:28:10.893
1416	bank:39ea7n193y5o:3:corkscrew punch	39ea7n193y5o	Corkscrew Punch	corkscrew punch	BANK	3	60	scraper	2026-12-02 20:28:10.893
1417	bank:39ea7n193y5o:3:liver shot	39ea7n193y5o	Liver Shot	liver shot	BANK	3	60	scraper	2026-12-02 20:28:10.893
1418	bank:39ea7n193y5o:3:check hook	39ea7n193y5o	Check Hook	check hook	BANK	3	60	scraper	2026-12-02 20:28:10.893
1419	bank:39ea7n193y5o:3:ali shuffle	39ea7n193y5o	Ali Shuffle	ali shuffle	BANK	3	60	scraper	2026-12-02 20:28:10.893
1420	bank:39ea7n193y5o:3:spinning elbow	39ea7n193y5o	Spinning Elbow	spinning elbow	BANK	3	60	scraper	2026-12-02 20:28:10.893
1421	bank:39ea7n193y5o:4:produnova	39ea7n193y5o	Produnova	produnova	BANK	4	85	scraper	2026-12-02 20:28:10.893
1422	bank:39ea7n193y5o:4:shaposhnikova	39ea7n193y5o	Shaposhnikova	shaposhnikova	BANK	4	85	scraper	2026-12-02 20:28:10.893
1423	bank:39ea7n193y5o:4:moors	39ea7n193y5o	Moors	moors	BANK	4	85	scraper	2026-12-02 20:28:10.893
1424	bank:39ea7n193y5o:4:def	39ea7n193y5o	Def	def	BANK	4	85	scraper	2026-12-02 20:28:10.893
1425	bank:39ea7n193y5o:4:peruvian necktie	39ea7n193y5o	Peruvian Necktie	peruvian necktie	BANK	4	85	scraper	2026-12-02 20:28:10.893
1426	bank:39ea7n193y5o:4:ezekiel choke	39ea7n193y5o	Ezekiel Choke	ezekiel choke	BANK	4	85	scraper	2026-12-02 20:28:10.893
1427	bank:39ea7n193y5o:4:sumi gaeshi	39ea7n193y5o	Sumi Gaeshi	sumi gaeshi	BANK	4	85	scraper	2026-12-02 20:28:10.893
1428	bank:39ea7n193y5o:4:ura nage	39ea7n193y5o	Ura Nage	ura nage	BANK	4	85	scraper	2026-12-02 20:28:10.893
1429	bank:39ea7n193y5o:4:gazelle punch	39ea7n193y5o	Gazelle Punch	gazelle punch	BANK	4	85	scraper	2026-12-02 20:28:10.893
1430	bank:39ea7n193y5o:4:lien air	39ea7n193y5o	Lien Air	lien air	BANK	4	85	scraper	2026-12-02 20:28:10.893
1431	bank:39ea7n193y5o:5:silivas	39ea7n193y5o	Silivas	silivas	BANK	5	100	scraper	2026-12-02 20:28:10.893
1432	bank:39ea7n193y5o:5:gogoplata	39ea7n193y5o	Gogoplata	gogoplata	BANK	5	100	scraper	2026-12-02 20:28:10.893
1433	bank:39ea7n193y5o:5:kani basami	39ea7n193y5o	Kani Basami	kani basami	BANK	5	100	scraper	2026-12-02 20:28:10.893
1434	bank:39ea7n193y5o:5:biles ii	39ea7n193y5o	Biles II	biles ii	BANK	5	100	scraper	2026-12-02 20:28:10.893
1435	bank:39ea7n193y5o:5:yurchenko double pike	39ea7n193y5o	Yurchenko Double Pike	yurchenko double pike	BANK	5	100	scraper	2026-12-02 20:28:10.893
1436	bank:39ea7n193y5o:5:shushunova	39ea7n193y5o	Shushunova	shushunova	BANK	5	100	scraper	2026-12-02 20:28:10.893
1437	bank:39ea7n193y5o:5:korbut flip	39ea7n193y5o	Korbut Flip	korbut flip	BANK	5	100	scraper	2026-12-02 20:28:10.893
1438	bank:39ea7n193y5o:5:tsukahara double pike	39ea7n193y5o	Tsukahara Double Pike	tsukahara double pike	BANK	5	100	scraper	2026-12-02 20:28:10.893
1439	bank:1ee3e516ba34:0:bucket	1ee3e516ba34	Bucket	bucket	BANK	0	10	scraper	2026-12-02 20:28:11.383
1440	bank:1ee3e516ba34:0:paint bucket	1ee3e516ba34	Paint Bucket	paint bucket	BANK	0	10	scraper	2026-12-02 20:28:11.383
1441	bank:1ee3e516ba34:0:bowl	1ee3e516ba34	Bowl	bowl	BANK	0	10	scraper	2026-12-02 20:28:11.383
1442	bank:1ee3e516ba34:0:paper towel	1ee3e516ba34	Paper Towel	paper towel	BANK	0	10	scraper	2026-12-02 20:28:11.383
1443	bank:1ee3e516ba34:0:towel	1ee3e516ba34	Towel	towel	BANK	0	10	scraper	2026-12-02 20:28:11.383
1444	bank:1ee3e516ba34:0:beach towel	1ee3e516ba34	Beach Towel	beach towel	BANK	0	10	scraper	2026-12-02 20:28:11.383
1445	bank:1ee3e516ba34:0:rag	1ee3e516ba34	Rag	rag	BANK	0	10	scraper	2026-12-02 20:28:11.383
1446	bank:1ee3e516ba34:0:rug	1ee3e516ba34	Rug	rug	BANK	0	10	scraper	2026-12-02 20:28:11.383
1447	bank:1ee3e516ba34:0:tarp	1ee3e516ba34	Tarp	tarp	BANK	0	10	scraper	2026-12-02 20:28:11.383
1448	bank:1ee3e516ba34:0:cooking pot	1ee3e516ba34	Cooking Pot	cooking pot	BANK	0	10	scraper	2026-12-02 20:28:11.383
1449	bank:1ee3e516ba34:1:cleaning bucket	1ee3e516ba34	Cleaning Bucket	cleaning bucket	BANK	1	15	scraper	2026-12-02 20:28:11.383
1450	bank:1ee3e516ba34:1:wash bucket	1ee3e516ba34	Wash Bucket	wash bucket	BANK	1	15	scraper	2026-12-02 20:28:11.383
1451	bank:1ee3e516ba34:1:ice bucket	1ee3e516ba34	Ice Bucket	ice bucket	BANK	1	15	scraper	2026-12-02 20:28:11.383
1452	bank:1ee3e516ba34:1:plastic bowl	1ee3e516ba34	Plastic Bowl	plastic bowl	BANK	1	15	scraper	2026-12-02 20:28:11.383
1453	bank:1ee3e516ba34:1:soup bowl	1ee3e516ba34	Soup Bowl	soup bowl	BANK	1	15	scraper	2026-12-02 20:28:11.383
1454	bank:1ee3e516ba34:1:cereal bowl	1ee3e516ba34	Cereal Bowl	cereal bowl	BANK	1	15	scraper	2026-12-02 20:28:11.383
1455	bank:1ee3e516ba34:1:food storage container	1ee3e516ba34	Food Storage Container	food storage container	BANK	1	15	scraper	2026-12-02 20:28:11.383
1456	bank:1ee3e516ba34:1:container	1ee3e516ba34	Container	container	BANK	1	15	scraper	2026-12-02 20:28:11.383
1457	bank:1ee3e516ba34:1:tray	1ee3e516ba34	Tray	tray	BANK	1	15	scraper	2026-12-02 20:28:11.383
1458	bank:1ee3e516ba34:1:bath towel	1ee3e516ba34	Bath Towel	bath towel	BANK	1	15	scraper	2026-12-02 20:28:11.383
1459	bank:1ee3e516ba34:2:mop bucket	1ee3e516ba34	Mop Bucket	mop bucket	BANK	2	30	scraper	2026-12-02 20:28:11.383
1460	bank:1ee3e516ba34:2:sand bucket	1ee3e516ba34	Sand Bucket	sand bucket	BANK	2	30	scraper	2026-12-02 20:28:11.383
1461	bank:1ee3e516ba34:2:mixing bowl	1ee3e516ba34	Mixing Bowl	mixing bowl	BANK	2	30	scraper	2026-12-02 20:28:11.383
1462	bank:1ee3e516ba34:2:metal bowl	1ee3e516ba34	Metal Bowl	metal bowl	BANK	2	30	scraper	2026-12-02 20:28:11.383
1463	bank:1ee3e516ba34:2:ceramic bowl	1ee3e516ba34	Ceramic Bowl	ceramic bowl	BANK	2	30	scraper	2026-12-02 20:28:11.383
1464	bank:1ee3e516ba34:2:glass bowl	1ee3e516ba34	Glass Bowl	glass bowl	BANK	2	30	scraper	2026-12-02 20:28:11.383
1465	bank:1ee3e516ba34:2:serving bowl	1ee3e516ba34	Serving Bowl	serving bowl	BANK	2	30	scraper	2026-12-02 20:28:11.383
1466	bank:1ee3e516ba34:2:rice bowl	1ee3e516ba34	Rice Bowl	rice bowl	BANK	2	30	scraper	2026-12-02 20:28:11.383
1467	bank:1ee3e516ba34:2:dog bowl	1ee3e516ba34	Dog Bowl	dog bowl	BANK	2	30	scraper	2026-12-02 20:28:11.383
1468	bank:1ee3e516ba34:2:washing up bowl	1ee3e516ba34	Washing-Up Bowl	washing up bowl	BANK	2	30	scraper	2026-12-02 20:28:11.383
1469	bank:1ee3e516ba34:3:beach bucket	1ee3e516ba34	Beach Bucket	beach bucket	BANK	3	60	scraper	2026-12-02 20:28:11.383
1470	bank:1ee3e516ba34:3:feed bucket	1ee3e516ba34	Feed Bucket	feed bucket	BANK	3	60	scraper	2026-12-02 20:28:11.383
1471	bank:1ee3e516ba34:3:salad bowl	1ee3e516ba34	Salad Bowl	salad bowl	BANK	3	60	scraper	2026-12-02 20:28:11.383
1472	bank:1ee3e516ba34:3:washbowl	1ee3e516ba34	Washbowl	washbowl	BANK	3	60	scraper	2026-12-02 20:28:11.383
1473	bank:1ee3e516ba34:3:pet bowl	1ee3e516ba34	Pet Bowl	pet bowl	BANK	3	60	scraper	2026-12-02 20:28:11.383
1474	bank:1ee3e516ba34:3:cat bowl	1ee3e516ba34	Cat Bowl	cat bowl	BANK	3	60	scraper	2026-12-02 20:28:11.383
1475	bank:1ee3e516ba34:3:wash tub	1ee3e516ba34	Wash Tub	wash tub	BANK	3	60	scraper	2026-12-02 20:28:11.383
1476	bank:1ee3e516ba34:3:washbasin	1ee3e516ba34	Washbasin	washbasin	BANK	3	60	scraper	2026-12-02 20:28:11.383
1477	bank:1ee3e516ba34:3:enamel basin	1ee3e516ba34	Enamel Basin	enamel basin	BANK	3	60	scraper	2026-12-02 20:28:11.383
1478	bank:1ee3e516ba34:3:hospital wash basin	1ee3e516ba34	Hospital Wash Basin	hospital wash basin	BANK	3	60	scraper	2026-12-02 20:28:11.383
1479	bank:1ee3e516ba34:4:livestock water bucket	1ee3e516ba34	Livestock Water Bucket	livestock water bucket	BANK	4	85	scraper	2026-12-02 20:28:11.383
1480	bank:1ee3e516ba34:4:coffee tin	1ee3e516ba34	Coffee Tin	coffee tin	BANK	4	85	scraper	2026-12-02 20:28:11.383
1481	bank:1ee3e516ba34:4:air handler drain pan	1ee3e516ba34	Air Handler Drain Pan	air handler drain pan	BANK	4	85	scraper	2026-12-02 20:28:11.383
1482	bank:1ee3e516ba34:4:boiler drip tray	1ee3e516ba34	Boiler Drip Tray	boiler drip tray	BANK	4	85	scraper	2026-12-02 20:28:11.383
1483	bank:1ee3e516ba34:4:spill containment berm	1ee3e516ba34	Spill Containment Berm	spill containment berm	BANK	4	85	scraper	2026-12-02 20:28:11.383
1484	bank:1ee3e516ba34:4:spill deck	1ee3e516ba34	Spill Deck	spill deck	BANK	4	85	scraper	2026-12-02 20:28:11.383
1485	bank:1ee3e516ba34:4:secondary containment bin	1ee3e516ba34	Secondary Containment Bin	secondary containment bin	BANK	4	85	scraper	2026-12-02 20:28:11.383
1486	bank:1ee3e516ba34:4:utility rug	1ee3e516ba34	Utility Rug	utility rug	BANK	4	85	scraper	2026-12-02 20:28:11.383
1487	bank:1ee3e516ba34:4:waterhog mat	1ee3e516ba34	Waterhog Mat	waterhog mat	BANK	4	85	scraper	2026-12-02 20:28:11.383
1488	bank:1ee3e516ba34:4:pipe leak diverter	1ee3e516ba34	Pipe Leak Diverter	pipe leak diverter	BANK	4	85	scraper	2026-12-02 20:28:11.383
1489	bank:1ee3e516ba34:5:emesis basin	1ee3e516ba34	Emesis Basin	emesis basin	BANK	5	100	scraper	2026-12-02 20:28:11.383
1490	bank:1ee3e516ba34:5:bus tub	1ee3e516ba34	Bus Tub	bus tub	BANK	5	100	scraper	2026-12-02 20:28:11.383
1491	bank:1ee3e516ba34:5:bunded pallet	1ee3e516ba34	Bunded Pallet	bunded pallet	BANK	5	100	scraper	2026-12-02 20:28:11.383
1492	bank:1ee3e516ba34:5:spill sock	1ee3e516ba34	Spill Sock	spill sock	BANK	5	100	scraper	2026-12-02 20:28:11.383
1493	bank:1ee3e516ba34:5:absorbent boom	1ee3e516ba34	Absorbent Boom	absorbent boom	BANK	5	100	scraper	2026-12-02 20:28:11.383
1494	bank:1fvnuq69w4jc:0:calories	1fvnuq69w4jc	Calories	calories	BANK	0	10	scraper	2026-12-02 20:28:12.358
1495	bank:1fvnuq69w4jc:0:total fat	1fvnuq69w4jc	Total Fat	total fat	BANK	0	10	scraper	2026-12-02 20:28:12.358
1496	bank:1fvnuq69w4jc:0:protein	1fvnuq69w4jc	Protein	protein	BANK	0	10	scraper	2026-12-02 20:28:12.358
1497	bank:1fvnuq69w4jc:1:saturated fat	1fvnuq69w4jc	Saturated Fat	saturated fat	BANK	1	15	scraper	2026-12-02 20:28:12.358
1498	bank:1fvnuq69w4jc:1:cholesterol	1fvnuq69w4jc	Cholesterol	cholesterol	BANK	1	15	scraper	2026-12-02 20:28:12.358
1499	bank:1fvnuq69w4jc:1:sodium	1fvnuq69w4jc	Sodium	sodium	BANK	1	15	scraper	2026-12-02 20:28:12.358
1500	bank:1fvnuq69w4jc:1:total carbohydrate	1fvnuq69w4jc	Total Carbohydrate	total carbohydrate	BANK	1	15	scraper	2026-12-02 20:28:12.358
1501	bank:1fvnuq69w4jc:1:dietary fiber	1fvnuq69w4jc	Dietary Fiber	dietary fiber	BANK	1	15	scraper	2026-12-02 20:28:12.358
1502	bank:1fvnuq69w4jc:1:total sugars	1fvnuq69w4jc	Total Sugars	total sugars	BANK	1	15	scraper	2026-12-02 20:28:12.358
1503	bank:1fvnuq69w4jc:1:serving size	1fvnuq69w4jc	Serving Size	serving size	BANK	1	15	scraper	2026-12-02 20:28:12.358
1504	bank:1fvnuq69w4jc:2:trans fat	1fvnuq69w4jc	Trans Fat	trans fat	BANK	2	30	scraper	2026-12-02 20:28:12.358
1505	bank:1fvnuq69w4jc:2:added sugars	1fvnuq69w4jc	Added Sugars	added sugars	BANK	2	30	scraper	2026-12-02 20:28:12.358
1506	bank:1fvnuq69w4jc:2:calcium	1fvnuq69w4jc	Calcium	calcium	BANK	2	30	scraper	2026-12-02 20:28:12.358
1507	bank:1fvnuq69w4jc:2:iron	1fvnuq69w4jc	Iron	iron	BANK	2	30	scraper	2026-12-02 20:28:12.358
1508	bank:1fvnuq69w4jc:2:servings per container	1fvnuq69w4jc	Servings Per Container	servings per container	BANK	2	30	scraper	2026-12-02 20:28:12.358
1509	bank:1fvnuq69w4jc:2:percent daily value	1fvnuq69w4jc	Percent Daily Value	percent daily value	BANK	2	30	scraper	2026-12-02 20:28:12.358
1510	bank:1fvnuq69w4jc:3:vitamin d	1fvnuq69w4jc	Vitamin D	vitamin d	BANK	3	60	scraper	2026-12-02 20:28:12.358
1511	bank:1fvnuq69w4jc:3:potassium	1fvnuq69w4jc	Potassium	potassium	BANK	3	60	scraper	2026-12-02 20:28:12.358
1512	bank:1fvnuq69w4jc:3:vitamin a	1fvnuq69w4jc	Vitamin A	vitamin a	BANK	3	60	scraper	2026-12-02 20:28:12.358
1513	bank:1fvnuq69w4jc:3:vitamin c	1fvnuq69w4jc	Vitamin C	vitamin c	BANK	3	60	scraper	2026-12-02 20:28:12.358
1514	bank:1fvnuq69w4jc:3:calories from fat	1fvnuq69w4jc	Calories From Fat	calories from fat	BANK	3	60	scraper	2026-12-02 20:28:12.358
1515	bank:1fvnuq69w4jc:3:sugar alcohol	1fvnuq69w4jc	Sugar Alcohol	sugar alcohol	BANK	3	60	scraper	2026-12-02 20:28:12.358
1516	bank:1fvnuq69w4jc:5:polyunsaturated fat	1fvnuq69w4jc	Polyunsaturated Fat	polyunsaturated fat	BANK	5	100	scraper	2026-12-02 20:28:12.358
1517	bank:1fvnuq69w4jc:5:monounsaturated fat	1fvnuq69w4jc	Monounsaturated Fat	monounsaturated fat	BANK	5	100	scraper	2026-12-02 20:28:12.358
1518	bank:1fvnuq69w4jc:5:soluble fiber	1fvnuq69w4jc	Soluble Fiber	soluble fiber	BANK	5	100	scraper	2026-12-02 20:28:12.358
1519	bank:3lri5jkjk7k1:0:lionel messi	3lri5jkjk7k1	Lionel Messi	lionel messi	BANK	0	10	scraper	2026-12-02 20:28:13.353
1520	bank:3lri5jkjk7k1:0:cristiano ronaldo	3lri5jkjk7k1	Cristiano Ronaldo	cristiano ronaldo	BANK	0	10	scraper	2026-12-02 20:28:13.353
1521	bank:3lri5jkjk7k1:0:pele	3lri5jkjk7k1	Pelé	pele	BANK	0	10	scraper	2026-12-02 20:28:13.353
1522	bank:3lri5jkjk7k1:0:diego maradona	3lri5jkjk7k1	Diego Maradona	diego maradona	BANK	0	10	scraper	2026-12-02 20:28:13.353
1523	bank:3lri5jkjk7k1:0:david beckham	3lri5jkjk7k1	David Beckham	david beckham	BANK	0	10	scraper	2026-12-02 20:28:13.353
1524	bank:3lri5jkjk7k1:0:kylian mbappe	3lri5jkjk7k1	Kylian Mbappé	kylian mbappe	BANK	0	10	scraper	2026-12-02 20:28:13.353
1525	bank:3lri5jkjk7k1:0:neymar	3lri5jkjk7k1	Neymar	neymar	BANK	0	10	scraper	2026-12-02 20:28:13.353
1526	bank:3lri5jkjk7k1:0:erling haaland	3lri5jkjk7k1	Erling Haaland	erling haaland	BANK	0	10	scraper	2026-12-02 20:28:13.353
1527	bank:3lri5jkjk7k1:0:wayne rooney	3lri5jkjk7k1	Wayne Rooney	wayne rooney	BANK	0	10	scraper	2026-12-02 20:28:13.353
1528	bank:3lri5jkjk7k1:0:harry kane	3lri5jkjk7k1	Harry Kane	harry kane	BANK	0	10	scraper	2026-12-02 20:28:13.353
1529	bank:3lri5jkjk7k1:1:zinedine zidane	3lri5jkjk7k1	Zinedine Zidane	zinedine zidane	BANK	1	15	scraper	2026-12-02 20:28:13.353
1530	bank:3lri5jkjk7k1:1:ronaldinho	3lri5jkjk7k1	Ronaldinho	ronaldinho	BANK	1	15	scraper	2026-12-02 20:28:13.353
1531	bank:3lri5jkjk7k1:1:ronaldo nazario	3lri5jkjk7k1	Ronaldo Nazário	ronaldo nazario	BANK	1	15	scraper	2026-12-02 20:28:13.353
1532	bank:3lri5jkjk7k1:1:thierry henry	3lri5jkjk7k1	Thierry Henry	thierry henry	BANK	1	15	scraper	2026-12-02 20:28:13.353
1533	bank:3lri5jkjk7k1:1:steven gerrard	3lri5jkjk7k1	Steven Gerrard	steven gerrard	BANK	1	15	scraper	2026-12-02 20:28:13.353
1534	bank:3lri5jkjk7k1:1:frank lampard	3lri5jkjk7k1	Frank Lampard	frank lampard	BANK	1	15	scraper	2026-12-02 20:28:13.353
1535	bank:3lri5jkjk7k1:1:jude bellingham	3lri5jkjk7k1	Jude Bellingham	jude bellingham	BANK	1	15	scraper	2026-12-02 20:28:13.353
1536	bank:3lri5jkjk7k1:1:kevin de bruyne	3lri5jkjk7k1	Kevin De Bruyne	kevin de bruyne	BANK	1	15	scraper	2026-12-02 20:28:13.353
1537	bank:3lri5jkjk7k1:1:lamine yamal	3lri5jkjk7k1	Lamine Yamal	lamine yamal	BANK	1	15	scraper	2026-12-02 20:28:13.353
1538	bank:3lri5jkjk7k1:1:bukayo saka	3lri5jkjk7k1	Bukayo Saka	bukayo saka	BANK	1	15	scraper	2026-12-02 20:28:13.353
1539	bank:3lri5jkjk7k1:2:sergio ramos	3lri5jkjk7k1	Sergio Ramos	sergio ramos	BANK	2	30	scraper	2026-12-02 20:28:13.353
1540	bank:3lri5jkjk7k1:2:paul pogba	3lri5jkjk7k1	Paul Pogba	paul pogba	BANK	2	30	scraper	2026-12-02 20:28:13.353
1541	bank:3lri5jkjk7k1:2:kaka	3lri5jkjk7k1	Kaká	kaka	BANK	2	30	scraper	2026-12-02 20:28:13.353
1542	bank:3lri5jkjk7k1:2:andres iniesta	3lri5jkjk7k1	Andrés Iniesta	andres iniesta	BANK	2	30	scraper	2026-12-02 20:28:13.353
1543	bank:3lri5jkjk7k1:2:xavi	3lri5jkjk7k1	Xavi	xavi	BANK	2	30	scraper	2026-12-02 20:28:13.353
1544	bank:3lri5jkjk7k1:2:karim benzema	3lri5jkjk7k1	Karim Benzema	karim benzema	BANK	2	30	scraper	2026-12-02 20:28:13.353
1545	bank:3lri5jkjk7k1:2:luis suarez	3lri5jkjk7k1	Luis Suárez	luis suarez	BANK	2	30	scraper	2026-12-02 20:28:13.353
1546	bank:3lri5jkjk7k1:2:gareth bale	3lri5jkjk7k1	Gareth Bale	gareth bale	BANK	2	30	scraper	2026-12-02 20:28:13.353
1547	bank:3lri5jkjk7k1:2:marcus rashford	3lri5jkjk7k1	Marcus Rashford	marcus rashford	BANK	2	30	scraper	2026-12-02 20:28:13.353
1548	bank:3lri5jkjk7k1:2:phil foden	3lri5jkjk7k1	Phil Foden	phil foden	BANK	2	30	scraper	2026-12-02 20:28:13.353
1549	bank:3lri5jkjk7k1:3:franz beckenbauer	3lri5jkjk7k1	Franz Beckenbauer	franz beckenbauer	BANK	3	60	scraper	2026-12-02 20:28:13.353
1550	bank:3lri5jkjk7k1:3:jamie vardy	3lri5jkjk7k1	Jamie Vardy	jamie vardy	BANK	3	60	scraper	2026-12-02 20:28:13.353
1551	bank:3lri5jkjk7k1:3:peter crouch	3lri5jkjk7k1	Peter Crouch	peter crouch	BANK	3	60	scraper	2026-12-02 20:28:13.353
1552	bank:3lri5jkjk7k1:3:jack grealish	3lri5jkjk7k1	Jack Grealish	jack grealish	BANK	3	60	scraper	2026-12-02 20:28:13.353
1553	bank:3lri5jkjk7k1:3:jordan pickford	3lri5jkjk7k1	Jordan Pickford	jordan pickford	BANK	3	60	scraper	2026-12-02 20:28:13.353
1554	bank:3lri5jkjk7k1:3:harry maguire	3lri5jkjk7k1	Harry Maguire	harry maguire	BANK	3	60	scraper	2026-12-02 20:28:13.353
1555	bank:3lri5jkjk7k1:3:cesc fabregas	3lri5jkjk7k1	Cesc Fàbregas	cesc fabregas	BANK	3	60	scraper	2026-12-02 20:28:13.353
1556	bank:3lri5jkjk7k1:3:fernando torres	3lri5jkjk7k1	Fernando Torres	fernando torres	BANK	3	60	scraper	2026-12-02 20:28:13.353
1557	bank:3lri5jkjk7k1:3:sergio aguero	3lri5jkjk7k1	Sergio Agüero	sergio aguero	BANK	3	60	scraper	2026-12-02 20:28:13.353
1558	bank:3lri5jkjk7k1:3:david silva	3lri5jkjk7k1	David Silva	david silva	BANK	3	60	scraper	2026-12-02 20:28:13.353
1559	bank:3lri5jkjk7k1:4:ruud van nistelrooy	3lri5jkjk7k1	Ruud van Nistelrooy	ruud van nistelrooy	BANK	4	85	scraper	2026-12-02 20:28:13.353
1560	bank:3lri5jkjk7k1:4:ruud gullit	3lri5jkjk7k1	Ruud Gullit	ruud gullit	BANK	4	85	scraper	2026-12-02 20:28:13.353
1561	bank:3lri5jkjk7k1:4:marco van basten	3lri5jkjk7k1	Marco van Basten	marco van basten	BANK	4	85	scraper	2026-12-02 20:28:13.353
1562	bank:3lri5jkjk7k1:4:fabio cannavaro	3lri5jkjk7k1	Fabio Cannavaro	fabio cannavaro	BANK	4	85	scraper	2026-12-02 20:28:13.353
1563	bank:3lri5jkjk7k1:4:andriy shevchenko	3lri5jkjk7k1	Andriy Shevchenko	andriy shevchenko	BANK	4	85	scraper	2026-12-02 20:28:13.353
1564	bank:3lri5jkjk7k1:4:eusebio	3lri5jkjk7k1	Eusébio	eusebio	BANK	4	85	scraper	2026-12-02 20:28:13.353
1565	bank:3lri5jkjk7k1:4:thibaut courtois	3lri5jkjk7k1	Thibaut Courtois	thibaut courtois	BANK	4	85	scraper	2026-12-02 20:28:13.353
1566	bank:3lri5jkjk7k1:4:yaya toure	3lri5jkjk7k1	Yaya Touré	yaya toure	BANK	4	85	scraper	2026-12-02 20:28:13.353
1567	bank:3lri5jkjk7k1:4:george weah	3lri5jkjk7k1	George Weah	george weah	BANK	4	85	scraper	2026-12-02 20:28:13.353
1568	bank:3lri5jkjk7k1:4:jay jay okocha	3lri5jkjk7k1	Jay-Jay Okocha	jay jay okocha	BANK	4	85	scraper	2026-12-02 20:28:13.353
1569	bank:3lri5jkjk7k1:5:lev yashin	3lri5jkjk7k1	Lev Yashin	lev yashin	BANK	5	100	scraper	2026-12-02 20:28:13.353
1570	bank:3lri5jkjk7k1:5:pavel nedved	3lri5jkjk7k1	Pavel Nedvěd	pavel nedved	BANK	5	100	scraper	2026-12-02 20:28:13.353
1571	bank:3lri5jkjk7k1:5:gheorghe hagi	3lri5jkjk7k1	Gheorghe Hagi	gheorghe hagi	BANK	5	100	scraper	2026-12-02 20:28:13.353
1572	bank:3lri5jkjk7k1:5:hristo stoichkov	3lri5jkjk7k1	Hristo Stoichkov	hristo stoichkov	BANK	5	100	scraper	2026-12-02 20:28:13.353
1573	bank:3lri5jkjk7k1:5:davor suker	3lri5jkjk7k1	Davor Šuker	davor suker	BANK	5	100	scraper	2026-12-02 20:28:13.353
1574	bank:3lri5jkjk7k1:5:michael laudrup	3lri5jkjk7k1	Michael Laudrup	michael laudrup	BANK	5	100	scraper	2026-12-02 20:28:13.353
1575	bank:3lri5jkjk7k1:5:just fontaine	3lri5jkjk7k1	Just Fontaine	just fontaine	BANK	5	100	scraper	2026-12-02 20:28:13.353
1576	bank:3lri5jkjk7k1:5:raymond kopa	3lri5jkjk7k1	Raymond Kopa	raymond kopa	BANK	5	100	scraper	2026-12-02 20:28:13.353
1577	bank:3lri5jkjk7k1:5:dixie dean	3lri5jkjk7k1	Dixie Dean	dixie dean	BANK	5	100	scraper	2026-12-02 20:28:13.353
1578	bank:3lri5jkjk7k1:5:tom finney	3lri5jkjk7k1	Tom Finney	tom finney	BANK	5	100	scraper	2026-12-02 20:28:13.353
1579	bank:7f11d1d0d2a4:0:gloves	7f11d1d0d2a4	Gloves	gloves	BANK	0	10	scraper	2026-12-02 20:28:14.249
1580	bank:7f11d1d0d2a4:0:rubber gloves	7f11d1d0d2a4	Rubber Gloves	rubber gloves	BANK	0	10	scraper	2026-12-02 20:28:14.249
1581	bank:7f11d1d0d2a4:0:soccer cleats	7f11d1d0d2a4	Soccer Cleats	soccer cleats	BANK	0	10	scraper	2026-12-02 20:28:14.249
1582	bank:7f11d1d0d2a4:0:pliers	7f11d1d0d2a4	Pliers	pliers	BANK	0	10	scraper	2026-12-02 20:28:14.249
1583	bank:7f11d1d0d2a4:0:chopsticks	7f11d1d0d2a4	Chopsticks	chopsticks	BANK	0	10	scraper	2026-12-02 20:28:14.249
1584	bank:7f11d1d0d2a4:1:work gloves	7f11d1d0d2a4	Work Gloves	work gloves	BANK	1	15	scraper	2026-12-02 20:28:14.249
1585	bank:7f11d1d0d2a4:1:gardening gloves	7f11d1d0d2a4	Gardening Gloves	gardening gloves	BANK	1	15	scraper	2026-12-02 20:28:14.249
1586	bank:7f11d1d0d2a4:1:weightlifting gloves	7f11d1d0d2a4	Weightlifting Gloves	weightlifting gloves	BANK	1	15	scraper	2026-12-02 20:28:14.249
1587	bank:7f11d1d0d2a4:1:goalkeeper gloves	7f11d1d0d2a4	Goalkeeper Gloves	goalkeeper gloves	BANK	1	15	scraper	2026-12-02 20:28:14.249
1588	bank:7f11d1d0d2a4:1:climbing chalk	7f11d1d0d2a4	Climbing Chalk	climbing chalk	BANK	1	15	scraper	2026-12-02 20:28:14.249
1589	bank:7f11d1d0d2a4:1:chalk	7f11d1d0d2a4	Chalk	chalk	BANK	1	15	scraper	2026-12-02 20:28:14.249
1590	bank:7f11d1d0d2a4:1:grip tape	7f11d1d0d2a4	Grip Tape	grip tape	BANK	1	15	scraper	2026-12-02 20:28:14.249
1591	bank:7f11d1d0d2a4:1:studded boots	7f11d1d0d2a4	Studded Boots	studded boots	BANK	1	15	scraper	2026-12-02 20:28:14.249
1592	bank:7f11d1d0d2a4:1:cleats	7f11d1d0d2a4	Cleats	cleats	BANK	1	15	scraper	2026-12-02 20:28:14.249
1593	bank:7f11d1d0d2a4:1:track spikes	7f11d1d0d2a4	Track Spikes	track spikes	BANK	1	15	scraper	2026-12-02 20:28:14.249
1594	bank:7f11d1d0d2a4:2:dishwashing gloves	7f11d1d0d2a4	Dishwashing Gloves	dishwashing gloves	BANK	2	30	scraper	2026-12-02 20:28:14.249
1595	bank:7f11d1d0d2a4:2:cut resistant gloves	7f11d1d0d2a4	Cut-Resistant Gloves	cut resistant gloves	BANK	2	30	scraper	2026-12-02 20:28:14.249
1596	bank:7f11d1d0d2a4:2:mechanic gloves	7f11d1d0d2a4	Mechanic Gloves	mechanic gloves	BANK	2	30	scraper	2026-12-02 20:28:14.249
1597	bank:7f11d1d0d2a4:2:climbing gloves	7f11d1d0d2a4	Climbing Gloves	climbing gloves	BANK	2	30	scraper	2026-12-02 20:28:14.249
1598	bank:7f11d1d0d2a4:2:gym gloves	7f11d1d0d2a4	Gym Gloves	gym gloves	BANK	2	30	scraper	2026-12-02 20:28:14.249
1599	bank:7f11d1d0d2a4:2:training gloves	7f11d1d0d2a4	Training Gloves	training gloves	BANK	2	30	scraper	2026-12-02 20:28:14.249
1600	bank:7f11d1d0d2a4:2:receiver gloves	7f11d1d0d2a4	Receiver Gloves	receiver gloves	BANK	2	30	scraper	2026-12-02 20:28:14.249
1601	bank:7f11d1d0d2a4:2:batting gloves	7f11d1d0d2a4	Batting Gloves	batting gloves	BANK	2	30	scraper	2026-12-02 20:28:14.249
1602	bank:7f11d1d0d2a4:2:golf glove	7f11d1d0d2a4	Golf Glove	golf glove	BANK	2	30	scraper	2026-12-02 20:28:14.249
1603	bank:7f11d1d0d2a4:2:cycling gloves	7f11d1d0d2a4	Cycling Gloves	cycling gloves	BANK	2	30	scraper	2026-12-02 20:28:14.249
1604	bank:7f11d1d0d2a4:3:belay gloves	7f11d1d0d2a4	Belay Gloves	belay gloves	BANK	3	60	scraper	2026-12-02 20:28:14.249
1605	bank:7f11d1d0d2a4:3:wakeboarding gloves	7f11d1d0d2a4	Wakeboarding Gloves	wakeboarding gloves	BANK	3	60	scraper	2026-12-02 20:28:14.249
1606	bank:7f11d1d0d2a4:3:pull up gloves	7f11d1d0d2a4	Pull-Up Gloves	pull up gloves	BANK	3	60	scraper	2026-12-02 20:28:14.249
1607	bank:7f11d1d0d2a4:3:calisthenics grips	7f11d1d0d2a4	Calisthenics Grips	calisthenics grips	BANK	3	60	scraper	2026-12-02 20:28:14.249
1608	bank:7f11d1d0d2a4:3:palm grips	7f11d1d0d2a4	Palm Grips	palm grips	BANK	3	60	scraper	2026-12-02 20:28:14.249
1609	bank:7f11d1d0d2a4:3:lifting hooks	7f11d1d0d2a4	Lifting Hooks	lifting hooks	BANK	3	60	scraper	2026-12-02 20:28:14.249
1610	bank:7f11d1d0d2a4:3:figure eight lifting straps	7f11d1d0d2a4	Figure-Eight Lifting Straps	figure eight lifting straps	BANK	3	60	scraper	2026-12-02 20:28:14.249
1611	bank:7f11d1d0d2a4:3:lifting strap	7f11d1d0d2a4	Lifting Strap	lifting strap	BANK	3	60	scraper	2026-12-02 20:28:14.249
1612	bank:7f11d1d0d2a4:3:dumbbell grip pad	7f11d1d0d2a4	Dumbbell Grip Pad	dumbbell grip pad	BANK	3	60	scraper	2026-12-02 20:28:14.249
1613	bank:7f11d1d0d2a4:3:barbell grip	7f11d1d0d2a4	Barbell Grip	barbell grip	BANK	3	60	scraper	2026-12-02 20:28:14.249
1614	bank:7f11d1d0d2a4:4:motorcycle grip	7f11d1d0d2a4	Motorcycle Grip	motorcycle grip	BANK	4	85	scraper	2026-12-02 20:28:14.249
1615	bank:7f11d1d0d2a4:4:scooter grip	7f11d1d0d2a4	Scooter Grip	scooter grip	BANK	4	85	scraper	2026-12-02 20:28:14.249
1616	bank:7f11d1d0d2a4:4:stomp pad	7f11d1d0d2a4	Stomp Pad	stomp pad	BANK	4	85	scraper	2026-12-02 20:28:14.249
1617	bank:7f11d1d0d2a4:4:snow socks	7f11d1d0d2a4	Snow Socks	snow socks	BANK	4	85	scraper	2026-12-02 20:28:14.249
1618	bank:7f11d1d0d2a4:4:sand ladders	7f11d1d0d2a4	Sand Ladders	sand ladders	BANK	4	85	scraper	2026-12-02 20:28:14.249
1619	bank:7f11d1d0d2a4:4:non slip grit additive	7f11d1d0d2a4	Non-Slip Grit Additive	non slip grit additive	BANK	4	85	scraper	2026-12-02 20:28:14.249
1620	bank:7f11d1d0d2a4:4:soft vise jaws	7f11d1d0d2a4	Soft Vise Jaws	soft vise jaws	BANK	4	85	scraper	2026-12-02 20:28:14.249
1621	bank:7f11d1d0d2a4:4:rubber jaw pads	7f11d1d0d2a4	Rubber Jaw Pads	rubber jaw pads	BANK	4	85	scraper	2026-12-02 20:28:14.249
1622	bank:7f11d1d0d2a4:4:guitar pick grip sticker	7f11d1d0d2a4	Guitar Pick Grip Sticker	guitar pick grip sticker	BANK	4	85	scraper	2026-12-02 20:28:14.249
1623	bank:7f11d1d0d2a4:4:rope grip	7f11d1d0d2a4	Rope Grip	rope grip	BANK	4	85	scraper	2026-12-02 20:28:14.249
1624	bank:7f11d1d0d2a4:5:dragon boat gloves	7f11d1d0d2a4	Dragon Boat Gloves	dragon boat gloves	BANK	5	100	scraper	2026-12-02 20:28:14.249
1625	bank:7f11d1d0d2a4:5:pine tar rag	7f11d1d0d2a4	Pine Tar Rag	pine tar rag	BANK	5	100	scraper	2026-12-02 20:28:14.249
1626	bank:7f11d1d0d2a4:5:ballet shoe grip pad	7f11d1d0d2a4	Ballet Shoe Grip Pad	ballet shoe grip pad	BANK	5	100	scraper	2026-12-02 20:28:14.249
1627	bank:7f11d1d0d2a4:5:skimboard wax	7f11d1d0d2a4	Skimboard Wax	skimboard wax	BANK	5	100	scraper	2026-12-02 20:28:14.249
1628	bank:7f11d1d0d2a4:5:recovery traction board	7f11d1d0d2a4	Recovery Traction Board	recovery traction board	BANK	5	100	scraper	2026-12-02 20:28:14.249
1629	bank:7f11d1d0d2a4:5:page turner finger cap	7f11d1d0d2a4	Page Turner Finger Cap	page turner finger cap	BANK	5	100	scraper	2026-12-02 20:28:14.249
1630	bank:7f11d1d0d2a4:5:fingertip moistener	7f11d1d0d2a4	Fingertip Moistener	fingertip moistener	BANK	5	100	scraper	2026-12-02 20:28:14.249
1631	bank:7f11d1d0d2a4:5:crutch handle pad	7f11d1d0d2a4	Crutch Handle Pad	crutch handle pad	BANK	5	100	scraper	2026-12-02 20:28:14.249
1632	bank:3lvrub6d6x5p:0:anne hathaway	3lvrub6d6x5p	Anne Hathaway	anne hathaway	BANK	0	10	scraper	2026-12-02 20:28:15.279
1633	bank:3lvrub6d6x5p:0:anna kendrick	3lvrub6d6x5p	Anna Kendrick	anna kendrick	BANK	0	10	scraper	2026-12-02 20:28:15.279
1634	bank:3lvrub6d6x5p:0:anne frank	3lvrub6d6x5p	Anne Frank	anne frank	BANK	0	10	scraper	2026-12-02 20:28:15.279
1635	bank:3lvrub6d6x5p:0:princess anne	3lvrub6d6x5p	Princess Anne	princess anne	BANK	0	10	scraper	2026-12-02 20:28:15.279
1636	bank:3lvrub6d6x5p:0:anne boleyn	3lvrub6d6x5p	Anne Boleyn	anne boleyn	BANK	0	10	scraper	2026-12-02 20:28:15.279
1637	bank:3lvrub6d6x5p:0:anna faris	3lvrub6d6x5p	Anna Faris	anna faris	BANK	0	10	scraper	2026-12-02 20:28:15.279
1638	bank:3lvrub6d6x5p:0:anna wintour	3lvrub6d6x5p	Anna Wintour	anna wintour	BANK	0	10	scraper	2026-12-02 20:28:15.279
1639	bank:3lvrub6d6x5p:1:anna nicole smith	3lvrub6d6x5p	Anna Nicole Smith	anna nicole smith	BANK	1	15	scraper	2026-12-02 20:28:15.279
1640	bank:3lvrub6d6x5p:1:anna kournikova	3lvrub6d6x5p	Anna Kournikova	anna kournikova	BANK	1	15	scraper	2026-12-02 20:28:15.279
1641	bank:3lvrub6d6x5p:1:queen anne	3lvrub6d6x5p	Queen Anne	queen anne	BANK	1	15	scraper	2026-12-02 20:28:15.279
1642	bank:3lvrub6d6x5p:1:anna paquin	3lvrub6d6x5p	Anna Paquin	anna paquin	BANK	1	15	scraper	2026-12-02 20:28:15.279
1643	bank:3lvrub6d6x5p:1:anne heche	3lvrub6d6x5p	Anne Heche	anne heche	BANK	1	15	scraper	2026-12-02 20:28:15.279
1644	bank:3lvrub6d6x5p:1:anna delvey	3lvrub6d6x5p	Anna Delvey	anna delvey	BANK	1	15	scraper	2026-12-02 20:28:15.279
1645	bank:3lvrub6d6x5p:1:anne of cleves	3lvrub6d6x5p	Anne of Cleves	anne of cleves	BANK	1	15	scraper	2026-12-02 20:28:15.279
1646	bank:3lvrub6d6x5p:1:anne robinson	3lvrub6d6x5p	Anne Robinson	anne robinson	BANK	1	15	scraper	2026-12-02 20:28:15.279
1647	bank:3lvrub6d6x5p:1:anna friel	3lvrub6d6x5p	Anna Friel	anna friel	BANK	1	15	scraper	2026-12-02 20:28:15.279
1648	bank:3lvrub6d6x5p:1:anne rice	3lvrub6d6x5p	Anne Rice	anne rice	BANK	1	15	scraper	2026-12-02 20:28:15.279
1649	bank:3lvrub6d6x5p:2:anne bancroft	3lvrub6d6x5p	Anne Bancroft	anne bancroft	BANK	2	30	scraper	2026-12-02 20:28:15.279
1650	bank:3lvrub6d6x5p:2:anne murray	3lvrub6d6x5p	Anne Murray	anne murray	BANK	2	30	scraper	2026-12-02 20:28:15.279
1651	bank:3lvrub6d6x5p:2:anna chlumsky	3lvrub6d6x5p	Anna Chlumsky	anna chlumsky	BANK	2	30	scraper	2026-12-02 20:28:15.279
1652	bank:3lvrub6d6x5p:2:anna camp	3lvrub6d6x5p	Anna Camp	anna camp	BANK	2	30	scraper	2026-12-02 20:28:15.279
1653	bank:3lvrub6d6x5p:2:anna maxwell martin	3lvrub6d6x5p	Anna Maxwell Martin	anna maxwell martin	BANK	2	30	scraper	2026-12-02 20:28:15.279
1654	bank:3lvrub6d6x5p:2:anna popplewell	3lvrub6d6x5p	Anna Popplewell	anna popplewell	BANK	2	30	scraper	2026-12-02 20:28:15.279
1655	bank:3lvrub6d6x5p:2:anna torv	3lvrub6d6x5p	Anna Torv	anna torv	BANK	2	30	scraper	2026-12-02 20:28:15.279
1656	bank:3lvrub6d6x5p:2:anna gunn	3lvrub6d6x5p	Anna Gunn	anna gunn	BANK	2	30	scraper	2026-12-02 20:28:15.279
1657	bank:3lvrub6d6x5p:2:anna sawai	3lvrub6d6x5p	Anna Sawai	anna sawai	BANK	2	30	scraper	2026-12-02 20:28:15.279
1658	bank:3lvrub6d6x5p:2:anna cathcart	3lvrub6d6x5p	Anna Cathcart	anna cathcart	BANK	2	30	scraper	2026-12-02 20:28:15.279
1659	bank:3lvrub6d6x5p:3:anna diop	3lvrub6d6x5p	Anna Diop	anna diop	BANK	3	60	scraper	2026-12-02 20:28:15.279
1660	bank:3lvrub6d6x5p:3:anna massey	3lvrub6d6x5p	Anna Massey	anna massey	BANK	3	60	scraper	2026-12-02 20:28:15.279
1661	bank:3lvrub6d6x5p:3:anna neagle	3lvrub6d6x5p	Anna Neagle	anna neagle	BANK	3	60	scraper	2026-12-02 20:28:15.279
1662	bank:3lvrub6d6x5p:3:anna deavere smith	3lvrub6d6x5p	Anna Deavere Smith	anna deavere smith	BANK	3	60	scraper	2026-12-02 20:28:15.279
1663	bank:3lvrub6d6x5p:3:anna konkle	3lvrub6d6x5p	Anna Konkle	anna konkle	BANK	3	60	scraper	2026-12-02 20:28:15.279
1664	bank:3lvrub6d6x5p:3:anna baryshnikov	3lvrub6d6x5p	Anna Baryshnikov	anna baryshnikov	BANK	3	60	scraper	2026-12-02 20:28:15.279
1665	bank:3lvrub6d6x5p:3:anna madeley	3lvrub6d6x5p	Anna Madeley	anna madeley	BANK	3	60	scraper	2026-12-02 20:28:15.279
1666	bank:3lvrub6d6x5p:3:anna calvi	3lvrub6d6x5p	Anna Calvi	anna calvi	BANK	3	60	scraper	2026-12-02 20:28:15.279
1667	bank:3lvrub6d6x5p:3:anna nalick	3lvrub6d6x5p	Anna Nalick	anna nalick	BANK	3	60	scraper	2026-12-02 20:28:15.279
1668	bank:3lvrub6d6x5p:3:anna quindlen	3lvrub6d6x5p	Anna Quindlen	anna quindlen	BANK	3	60	scraper	2026-12-02 20:28:15.279
1669	bank:3lvrub6d6x5p:4:anna leonowens	3lvrub6d6x5p	Anna Leonowens	anna leonowens	BANK	4	85	scraper	2026-12-02 20:28:15.279
1670	bank:3lvrub6d6x5p:4:anna wilson jones	3lvrub6d6x5p	Anna Wilson-Jones	anna wilson jones	BANK	4	85	scraper	2026-12-02 20:28:15.279
1671	bank:3lvrub6d6x5p:4:anna vissi	3lvrub6d6x5p	Anna Vissi	anna vissi	BANK	4	85	scraper	2026-12-02 20:28:15.279
1672	bank:3lvrub6d6x5p:4:anna tatangelo	3lvrub6d6x5p	Anna Tatangelo	anna tatangelo	BANK	4	85	scraper	2026-12-02 20:28:15.279
1673	bank:3lvrub6d6x5p:4:anna oxa	3lvrub6d6x5p	Anna Oxa	anna oxa	BANK	4	85	scraper	2026-12-02 20:28:15.279
1674	bank:3lvrub6d6x5p:4:anna german	3lvrub6d6x5p	Anna German	anna german	BANK	4	85	scraper	2026-12-02 20:28:15.279
1675	bank:3lvrub6d6x5p:4:anna atkins	3lvrub6d6x5p	Anna Atkins	anna atkins	BANK	4	85	scraper	2026-12-02 20:28:15.279
1676	bank:3lvrub6d6x5p:4:anna ewers	3lvrub6d6x5p	Anna Ewers	anna ewers	BANK	4	85	scraper	2026-12-02 20:28:15.279
1677	bank:3lvrub6d6x5p:4:anna kiesenhofer	3lvrub6d6x5p	Anna Kiesenhofer	anna kiesenhofer	BANK	4	85	scraper	2026-12-02 20:28:15.279
1678	bank:3lvrub6d6x5p:4:anna van der breggen	3lvrub6d6x5p	Anna van der Breggen	anna van der breggen	BANK	4	85	scraper	2026-12-02 20:28:15.279
1679	bank:3lvrub6d6x5p:5:anne conway	3lvrub6d6x5p	Anne Conway	anne conway	BANK	5	100	scraper	2026-12-02 20:28:15.279
1680	bank:3lvrub6d6x5p:5:anne finch	3lvrub6d6x5p	Anne Finch	anne finch	BANK	5	100	scraper	2026-12-02 20:28:15.279
1681	bank:3lvrub6d6x5p:5:anne killigrew	3lvrub6d6x5p	Anne Killigrew	anne killigrew	BANK	5	100	scraper	2026-12-02 20:28:15.279
1682	bank:3lvrub6d6x5p:5:anne truitt	3lvrub6d6x5p	Anne Truitt	anne truitt	BANK	5	100	scraper	2026-12-02 20:28:15.279
1683	bank:3lvrub6d6x5p:5:anne desclos	3lvrub6d6x5p	Anne Desclos	anne desclos	BANK	5	100	scraper	2026-12-02 20:28:15.279
1684	bank:3lvrub6d6x5p:5:anna seghers	3lvrub6d6x5p	Anna Seghers	anna seghers	BANK	5	100	scraper	2026-12-02 20:28:15.279
1685	bank:3lvrub6d6x5p:5:anna kavan	3lvrub6d6x5p	Anna Kavan	anna kavan	BANK	5	100	scraper	2026-12-02 20:28:15.279
1686	bank:3lvrub6d6x5p:5:anna laetitia barbauld	3lvrub6d6x5p	Anna Laetitia Barbauld	anna laetitia barbauld	BANK	5	100	scraper	2026-12-02 20:28:15.279
1687	bank:3lvrub6d6x5p:5:anna seward	3lvrub6d6x5p	Anna Seward	anna seward	BANK	5	100	scraper	2026-12-02 20:28:15.279
1688	bank:3lvrub6d6x5p:5:anne haug	3lvrub6d6x5p	Anne Haug	anne haug	BANK	5	100	scraper	2026-12-02 20:28:15.279
1689	bank:dj68m81v6eop:0:smirnoff	dj68m81v6eop	Smirnoff	smirnoff	BANK	0	10	scraper	2026-12-02 20:28:16.225
1690	bank:dj68m81v6eop:0:jack daniels	dj68m81v6eop	Jack Daniels	jack daniels	BANK	0	10	scraper	2026-12-02 20:28:16.225
1691	bank:dj68m81v6eop:0:bacardi	dj68m81v6eop	Bacardi	bacardi	BANK	0	10	scraper	2026-12-02 20:28:16.225
1692	bank:dj68m81v6eop:0:jose cuervo	dj68m81v6eop	Jose Cuervo	jose cuervo	BANK	0	10	scraper	2026-12-02 20:28:16.225
1693	bank:dj68m81v6eop:0:hennessy	dj68m81v6eop	Hennessy	hennessy	BANK	0	10	scraper	2026-12-02 20:28:16.225
1694	bank:dj68m81v6eop:1:grey goose	dj68m81v6eop	Grey Goose	grey goose	BANK	1	15	scraper	2026-12-02 20:28:16.225
1695	bank:dj68m81v6eop:1:captain morgan	dj68m81v6eop	Captain Morgan	captain morgan	BANK	1	15	scraper	2026-12-02 20:28:16.225
1696	bank:dj68m81v6eop:1:absolut	dj68m81v6eop	Absolut	absolut	BANK	1	15	scraper	2026-12-02 20:28:16.225
1697	bank:dj68m81v6eop:1:jameson	dj68m81v6eop	Jameson	jameson	BANK	1	15	scraper	2026-12-02 20:28:16.225
1698	bank:dj68m81v6eop:1:baileys	dj68m81v6eop	Baileys	baileys	BANK	1	15	scraper	2026-12-02 20:28:16.225
1699	bank:dj68m81v6eop:1:jim beam	dj68m81v6eop	Jim Beam	jim beam	BANK	1	15	scraper	2026-12-02 20:28:16.225
1700	bank:dj68m81v6eop:1:tanqueray	dj68m81v6eop	Tanqueray	tanqueray	BANK	1	15	scraper	2026-12-02 20:28:16.225
1701	bank:dj68m81v6eop:1:crown royal	dj68m81v6eop	Crown Royal	crown royal	BANK	1	15	scraper	2026-12-02 20:28:16.225
1702	bank:dj68m81v6eop:1:patron	dj68m81v6eop	Patron	patron	BANK	1	15	scraper	2026-12-02 20:28:16.225
1703	bank:dj68m81v6eop:1:fireball	dj68m81v6eop	Fireball	fireball	BANK	1	15	scraper	2026-12-02 20:28:16.225
1704	bank:dj68m81v6eop:2:johnnie walker	dj68m81v6eop	Johnnie Walker	johnnie walker	BANK	2	30	scraper	2026-12-02 20:28:16.225
1705	bank:dj68m81v6eop:2:glenfiddich	dj68m81v6eop	Glenfiddich	glenfiddich	BANK	2	30	scraper	2026-12-02 20:28:16.225
1706	bank:dj68m81v6eop:2:chivas regal	dj68m81v6eop	Chivas Regal	chivas regal	BANK	2	30	scraper	2026-12-02 20:28:16.225
1707	bank:dj68m81v6eop:2:makers mark	dj68m81v6eop	Maker's Mark	makers mark	BANK	2	30	scraper	2026-12-02 20:28:16.225
1708	bank:dj68m81v6eop:2:ardbeg	dj68m81v6eop	Ardbeg	ardbeg	BANK	2	30	scraper	2026-12-02 20:28:16.225
1709	bank:dj68m81v6eop:2:macallan	dj68m81v6eop	Macallan	macallan	BANK	2	30	scraper	2026-12-02 20:28:16.225
1710	bank:dj68m81v6eop:2:don julio	dj68m81v6eop	Don Julio	don julio	BANK	2	30	scraper	2026-12-02 20:28:16.225
1711	bank:dj68m81v6eop:2:seagrams	dj68m81v6eop	Seagram's	seagrams	BANK	2	30	scraper	2026-12-02 20:28:16.225
1712	bank:dj68m81v6eop:2:kahlua	dj68m81v6eop	Kahlua	kahlua	BANK	2	30	scraper	2026-12-02 20:28:16.225
1713	bank:dj68m81v6eop:2:malibu	dj68m81v6eop	Malibu	malibu	BANK	2	30	scraper	2026-12-02 20:28:16.225
1714	bank:dj68m81v6eop:3:whitley neill	dj68m81v6eop	Whitley Neill	whitley neill	BANK	3	60	scraper	2026-12-02 20:28:16.225
1715	bank:dj68m81v6eop:3:the glenlivet	dj68m81v6eop	The Glenlivet	the glenlivet	BANK	3	60	scraper	2026-12-02 20:28:16.225
1716	bank:dj68m81v6eop:3:oban	dj68m81v6eop	Oban	oban	BANK	3	60	scraper	2026-12-02 20:28:16.225
1717	bank:dj68m81v6eop:3:talisker	dj68m81v6eop	Talisker	talisker	BANK	3	60	scraper	2026-12-02 20:28:16.225
1718	bank:dj68m81v6eop:3:laphroaig	dj68m81v6eop	Laphroaig	laphroaig	BANK	3	60	scraper	2026-12-02 20:28:16.225
1719	bank:dj68m81v6eop:3:lagavulin	dj68m81v6eop	Lagavulin	lagavulin	BANK	3	60	scraper	2026-12-02 20:28:16.225
1720	bank:dj68m81v6eop:3:balvenie	dj68m81v6eop	Balvenie	balvenie	BANK	3	60	scraper	2026-12-02 20:28:16.225
1721	bank:dj68m81v6eop:3:bookers	dj68m81v6eop	Booker's	bookers	BANK	3	60	scraper	2026-12-02 20:28:16.225
1722	bank:dj68m81v6eop:3:knob creek	dj68m81v6eop	Knob Creek	knob creek	BANK	3	60	scraper	2026-12-02 20:28:16.225
1723	bank:dj68m81v6eop:3:sazerac	dj68m81v6eop	Sazerac	sazerac	BANK	3	60	scraper	2026-12-02 20:28:16.225
1724	bank:dj68m81v6eop:4:malfy	dj68m81v6eop	Malfy	malfy	BANK	4	85	scraper	2026-12-02 20:28:16.225
1725	bank:dj68m81v6eop:4:roku	dj68m81v6eop	Roku	roku	BANK	4	85	scraper	2026-12-02 20:28:16.225
1726	bank:dj68m81v6eop:4:ki no bi	dj68m81v6eop	Ki No Bi	ki no bi	BANK	4	85	scraper	2026-12-02 20:28:16.225
1727	bank:dj68m81v6eop:4:sipsmith	dj68m81v6eop	Sipsmith	sipsmith	BANK	4	85	scraper	2026-12-02 20:28:16.225
1728	bank:dj68m81v6eop:4:nolets	dj68m81v6eop	Nolet's	nolets	BANK	4	85	scraper	2026-12-02 20:28:16.225
1729	bank:dj68m81v6eop:4:aviation	dj68m81v6eop	Aviation	aviation	BANK	4	85	scraper	2026-12-02 20:28:16.225
1730	bank:dj68m81v6eop:4:leopold bros	dj68m81v6eop	Leopold Bros	leopold bros	BANK	4	85	scraper	2026-12-02 20:28:16.225
1731	bank:dj68m81v6eop:4:new riff	dj68m81v6eop	New Riff	new riff	BANK	4	85	scraper	2026-12-02 20:28:16.225
1732	bank:dj68m81v6eop:4:stagg	dj68m81v6eop	Stagg	stagg	BANK	4	85	scraper	2026-12-02 20:28:16.225
1733	bank:dj68m81v6eop:4:eagle rare	dj68m81v6eop	Eagle Rare	eagle rare	BANK	4	85	scraper	2026-12-02 20:28:16.225
1734	bank:dj68m81v6eop:5:destileria limtuaco	dj68m81v6eop	Destileria Limtuaco	destileria limtuaco	BANK	5	100	scraper	2026-12-02 20:28:16.225
1735	bank:dj68m81v6eop:5:hogar	dj68m81v6eop	Hogar	hogar	BANK	5	100	scraper	2026-12-02 20:28:16.225
1736	bank:dj68m81v6eop:5:rutte	dj68m81v6eop	Rutte	rutte	BANK	5	100	scraper	2026-12-02 20:28:16.225
1737	bank:dj68m81v6eop:5:filliers	dj68m81v6eop	Filliers	filliers	BANK	5	100	scraper	2026-12-02 20:28:16.225
1738	bank:dj68m81v6eop:5:oude meester	dj68m81v6eop	Oude Meester	oude meester	BANK	5	100	scraper	2026-12-02 20:28:16.225
1739	bank:dj68m81v6eop:5:cruz blanco	dj68m81v6eop	Cruz Blanco	cruz blanco	BANK	5	100	scraper	2026-12-02 20:28:16.225
1740	bank:dj68m81v6eop:5:los arango	dj68m81v6eop	Los Arango	los arango	BANK	5	100	scraper	2026-12-02 20:28:16.225
1741	bank:dj68m81v6eop:5:iguana	dj68m81v6eop	Iguana	iguana	BANK	5	100	scraper	2026-12-02 20:28:16.225
1742	bank:dj68m81v6eop:5:pitu	dj68m81v6eop	Pitu	pitu	BANK	5	100	scraper	2026-12-02 20:28:16.225
1743	bank:dj68m81v6eop:5:velho barreiro	dj68m81v6eop	Velho Barreiro	velho barreiro	BANK	5	100	scraper	2026-12-02 20:28:16.225
1744	bank:jxf9k2emjqaq:0:gun	jxf9k2emjqaq	Gun	gun	BANK	0	10	scraper	2026-12-02 20:29:24.154
1745	bank:jxf9k2emjqaq:0:knife	jxf9k2emjqaq	Knife	knife	BANK	0	10	scraper	2026-12-02 20:29:24.154
1746	bank:jxf9k2emjqaq:0:sword	jxf9k2emjqaq	Sword	sword	BANK	0	10	scraper	2026-12-02 20:29:24.154
1747	bank:jxf9k2emjqaq:0:bow and arrow	jxf9k2emjqaq	Bow and Arrow	bow and arrow	BANK	0	10	scraper	2026-12-02 20:29:24.154
1748	bank:jxf9k2emjqaq:0:bomb	jxf9k2emjqaq	Bomb	bomb	BANK	0	10	scraper	2026-12-02 20:29:24.154
1749	bank:jxf9k2emjqaq:0:spear	jxf9k2emjqaq	Spear	spear	BANK	0	10	scraper	2026-12-02 20:29:24.154
1750	bank:jxf9k2emjqaq:0:axe	jxf9k2emjqaq	Axe	axe	BANK	0	10	scraper	2026-12-02 20:29:24.154
1751	bank:jxf9k2emjqaq:0:rifle	jxf9k2emjqaq	Rifle	rifle	BANK	0	10	scraper	2026-12-02 20:29:24.154
1752	bank:jxf9k2emjqaq:0:pistol	jxf9k2emjqaq	Pistol	pistol	BANK	0	10	scraper	2026-12-02 20:29:24.154
1753	bank:jxf9k2emjqaq:0:grenade	jxf9k2emjqaq	Grenade	grenade	BANK	0	10	scraper	2026-12-02 20:29:24.154
1754	bank:jxf9k2emjqaq:1:shotgun	jxf9k2emjqaq	Shotgun	shotgun	BANK	1	15	scraper	2026-12-02 20:29:24.154
1755	bank:jxf9k2emjqaq:1:dagger	jxf9k2emjqaq	Dagger	dagger	BANK	1	15	scraper	2026-12-02 20:29:24.154
1756	bank:jxf9k2emjqaq:1:machine gun	jxf9k2emjqaq	Machine Gun	machine gun	BANK	1	15	scraper	2026-12-02 20:29:24.154
1757	bank:jxf9k2emjqaq:1:crossbow	jxf9k2emjqaq	Crossbow	crossbow	BANK	1	15	scraper	2026-12-02 20:29:24.154
1758	bank:jxf9k2emjqaq:1:nuclear bomb	jxf9k2emjqaq	Nuclear Bomb	nuclear bomb	BANK	1	15	scraper	2026-12-02 20:29:24.154
1759	bank:jxf9k2emjqaq:1:missile	jxf9k2emjqaq	Missile	missile	BANK	1	15	scraper	2026-12-02 20:29:24.154
1760	bank:jxf9k2emjqaq:1:club	jxf9k2emjqaq	Club	club	BANK	1	15	scraper	2026-12-02 20:29:24.154
1761	bank:jxf9k2emjqaq:1:baseball bat	jxf9k2emjqaq	Baseball Bat	baseball bat	BANK	1	15	scraper	2026-12-02 20:29:24.154
1762	bank:jxf9k2emjqaq:1:mace	jxf9k2emjqaq	Mace	mace	BANK	1	15	scraper	2026-12-02 20:29:24.154
1763	bank:jxf9k2emjqaq:1:cannon	jxf9k2emjqaq	Cannon	cannon	BANK	1	15	scraper	2026-12-02 20:29:24.154
1764	bank:jxf9k2emjqaq:2:revolver	jxf9k2emjqaq	Revolver	revolver	BANK	2	30	scraper	2026-12-02 20:29:24.154
1765	bank:jxf9k2emjqaq:2:sniper rifle	jxf9k2emjqaq	Sniper Rifle	sniper rifle	BANK	2	30	scraper	2026-12-02 20:29:24.154
1766	bank:jxf9k2emjqaq:2:nunchucks	jxf9k2emjqaq	Nunchucks	nunchucks	BANK	2	30	scraper	2026-12-02 20:29:24.154
1767	bank:jxf9k2emjqaq:2:katana	jxf9k2emjqaq	Katana	katana	BANK	2	30	scraper	2026-12-02 20:29:24.154
1768	bank:jxf9k2emjqaq:2:whip	jxf9k2emjqaq	Whip	whip	BANK	2	30	scraper	2026-12-02 20:29:24.154
1769	bank:jxf9k2emjqaq:2:slingshot	jxf9k2emjqaq	Slingshot	slingshot	BANK	2	30	scraper	2026-12-02 20:29:24.154
1770	bank:jxf9k2emjqaq:2:catapult	jxf9k2emjqaq	Catapult	catapult	BANK	2	30	scraper	2026-12-02 20:29:24.154
1771	bank:jxf9k2emjqaq:2:sling	jxf9k2emjqaq	Sling	sling	BANK	2	30	scraper	2026-12-02 20:29:24.154
1772	bank:jxf9k2emjqaq:2:bazooka	jxf9k2emjqaq	Bazooka	bazooka	BANK	2	30	scraper	2026-12-02 20:29:24.154
1773	bank:jxf9k2emjqaq:2:rocket launcher	jxf9k2emjqaq	Rocket Launcher	rocket launcher	BANK	2	30	scraper	2026-12-02 20:29:24.154
1774	bank:jxf9k2emjqaq:3:blowgun	jxf9k2emjqaq	Blowgun	blowgun	BANK	3	60	scraper	2026-12-02 20:29:24.154
1775	bank:jxf9k2emjqaq:3:halberd	jxf9k2emjqaq	Halberd	halberd	BANK	3	60	scraper	2026-12-02 20:29:24.154
1776	bank:jxf9k2emjqaq:3:flail	jxf9k2emjqaq	Flail	flail	BANK	3	60	scraper	2026-12-02 20:29:24.154
1777	bank:jxf9k2emjqaq:3:broadsword	jxf9k2emjqaq	Broadsword	broadsword	BANK	3	60	scraper	2026-12-02 20:29:24.154
1778	bank:jxf9k2emjqaq:3:trebuchet	jxf9k2emjqaq	Trebuchet	trebuchet	BANK	3	60	scraper	2026-12-02 20:29:24.154
1779	bank:jxf9k2emjqaq:3:battering ram	jxf9k2emjqaq	Battering Ram	battering ram	BANK	3	60	scraper	2026-12-02 20:29:24.154
1780	bank:jxf9k2emjqaq:3:pike	jxf9k2emjqaq	Pike	pike	BANK	3	60	scraper	2026-12-02 20:29:24.154
1781	bank:jxf9k2emjqaq:3:mortar	jxf9k2emjqaq	Mortar	mortar	BANK	3	60	scraper	2026-12-02 20:29:24.154
1782	bank:jxf9k2emjqaq:3:howitzer	jxf9k2emjqaq	Howitzer	howitzer	BANK	3	60	scraper	2026-12-02 20:29:24.154
1783	bank:jxf9k2emjqaq:3:harpoon	jxf9k2emjqaq	Harpoon	harpoon	BANK	3	60	scraper	2026-12-02 20:29:24.154
1784	bank:jxf9k2emjqaq:4:kukri	jxf9k2emjqaq	Kukri	kukri	BANK	4	85	scraper	2026-12-02 20:29:24.154
1785	bank:jxf9k2emjqaq:4:naginata	jxf9k2emjqaq	Naginata	naginata	BANK	4	85	scraper	2026-12-02 20:29:24.154
1786	bank:jxf9k2emjqaq:4:glaive	jxf9k2emjqaq	Glaive	glaive	BANK	4	85	scraper	2026-12-02 20:29:24.154
1787	bank:jxf9k2emjqaq:4:poleaxe	jxf9k2emjqaq	Poleaxe	poleaxe	BANK	4	85	scraper	2026-12-02 20:29:24.154
1788	bank:jxf9k2emjqaq:4:kunai	jxf9k2emjqaq	Kunai	kunai	BANK	4	85	scraper	2026-12-02 20:29:24.154
1789	bank:jxf9k2emjqaq:4:chakram	jxf9k2emjqaq	Chakram	chakram	BANK	4	85	scraper	2026-12-02 20:29:24.154
1790	bank:jxf9k2emjqaq:4:atlatl	jxf9k2emjqaq	Atlatl	atlatl	BANK	4	85	scraper	2026-12-02 20:29:24.154
1791	bank:jxf9k2emjqaq:4:falchion	jxf9k2emjqaq	Falchion	falchion	BANK	4	85	scraper	2026-12-02 20:29:24.154
1792	bank:jxf9k2emjqaq:4:gladius	jxf9k2emjqaq	Gladius	gladius	BANK	4	85	scraper	2026-12-02 20:29:24.154
1793	bank:jxf9k2emjqaq:4:wakizashi	jxf9k2emjqaq	Wakizashi	wakizashi	BANK	4	85	scraper	2026-12-02 20:29:24.154
1794	bank:jxf9k2emjqaq:5:shillelagh	jxf9k2emjqaq	Shillelagh	shillelagh	BANK	5	100	scraper	2026-12-02 20:29:24.154
1795	bank:jxf9k2emjqaq:5:kpinga	jxf9k2emjqaq	Kpinga	kpinga	BANK	5	100	scraper	2026-12-02 20:29:24.154
1796	bank:jxf9k2emjqaq:5:mambele	jxf9k2emjqaq	Mambele	mambele	BANK	5	100	scraper	2026-12-02 20:29:24.154
1797	bank:jxf9k2emjqaq:5:francisca	jxf9k2emjqaq	Francisca	francisca	BANK	5	100	scraper	2026-12-02 20:29:24.154
1798	bank:jxf9k2emjqaq:5:misericorde	jxf9k2emjqaq	Misericorde	misericorde	BANK	5	100	scraper	2026-12-02 20:29:24.154
1799	bank:jxf9k2emjqaq:5:patu	jxf9k2emjqaq	Patu	patu	BANK	5	100	scraper	2026-12-02 20:29:24.154
1800	bank:jxf9k2emjqaq:5:nulla nulla	jxf9k2emjqaq	Nulla Nulla	nulla nulla	BANK	5	100	scraper	2026-12-02 20:29:24.154
1801	bank:jxf9k2emjqaq:5:xiphos	jxf9k2emjqaq	Xiphos	xiphos	BANK	5	100	scraper	2026-12-02 20:29:24.154
1802	bank:jxf9k2emjqaq:5:shotel	jxf9k2emjqaq	Shotel	shotel	BANK	5	100	scraper	2026-12-02 20:29:24.154
1803	bank:jxf9k2emjqaq:5:bagh nakh	jxf9k2emjqaq	Bagh Nakh	bagh nakh	BANK	5	100	scraper	2026-12-02 20:29:24.154
1804	bank:2h1jbrlmxcsz:0:frankensteins monster	2h1jbrlmxcsz	Frankenstein's Monster	frankensteins monster	BANK	0	10	scraper	2026-12-02 20:29:24.972
1805	bank:2h1jbrlmxcsz:0:dracula	2h1jbrlmxcsz	Dracula	dracula	BANK	0	10	scraper	2026-12-02 20:29:24.972
1806	bank:2h1jbrlmxcsz:0:godzilla	2h1jbrlmxcsz	Godzilla	godzilla	BANK	0	10	scraper	2026-12-02 20:29:24.972
1807	bank:2h1jbrlmxcsz:0:bigfoot	2h1jbrlmxcsz	Bigfoot	bigfoot	BANK	0	10	scraper	2026-12-02 20:29:24.972
1808	bank:2h1jbrlmxcsz:0:loch ness monster	2h1jbrlmxcsz	Loch Ness Monster	loch ness monster	BANK	0	10	scraper	2026-12-02 20:29:24.972
1809	bank:2h1jbrlmxcsz:0:vampire	2h1jbrlmxcsz	Vampire	vampire	BANK	0	10	scraper	2026-12-02 20:29:24.972
1810	bank:2h1jbrlmxcsz:0:werewolf	2h1jbrlmxcsz	Werewolf	werewolf	BANK	0	10	scraper	2026-12-02 20:29:24.972
1811	bank:2h1jbrlmxcsz:0:zombie	2h1jbrlmxcsz	Zombie	zombie	BANK	0	10	scraper	2026-12-02 20:29:24.972
1812	bank:2h1jbrlmxcsz:0:king kong	2h1jbrlmxcsz	King Kong	king kong	BANK	0	10	scraper	2026-12-02 20:29:24.972
1813	bank:2h1jbrlmxcsz:0:cookie monster	2h1jbrlmxcsz	Cookie Monster	cookie monster	BANK	0	10	scraper	2026-12-02 20:29:24.972
1814	bank:2h1jbrlmxcsz:1:mummy	2h1jbrlmxcsz	Mummy	mummy	BANK	1	15	scraper	2026-12-02 20:29:24.972
1815	bank:2h1jbrlmxcsz:1:yeti	2h1jbrlmxcsz	Yeti	yeti	BANK	1	15	scraper	2026-12-02 20:29:24.972
1816	bank:2h1jbrlmxcsz:1:kraken	2h1jbrlmxcsz	Kraken	kraken	BANK	1	15	scraper	2026-12-02 20:29:24.972
1817	bank:2h1jbrlmxcsz:1:dragon	2h1jbrlmxcsz	Dragon	dragon	BANK	1	15	scraper	2026-12-02 20:29:24.972
1818	bank:2h1jbrlmxcsz:1:sulley	2h1jbrlmxcsz	Sulley	sulley	BANK	1	15	scraper	2026-12-02 20:29:24.972
1819	bank:2h1jbrlmxcsz:1:mike wazowski	2h1jbrlmxcsz	Mike Wazowski	mike wazowski	BANK	1	15	scraper	2026-12-02 20:29:24.972
1820	bank:2h1jbrlmxcsz:1:medusa	2h1jbrlmxcsz	Medusa	medusa	BANK	1	15	scraper	2026-12-02 20:29:24.972
1821	bank:2h1jbrlmxcsz:1:cyclops	2h1jbrlmxcsz	Cyclops	cyclops	BANK	1	15	scraper	2026-12-02 20:29:24.972
1822	bank:2h1jbrlmxcsz:1:ogre	2h1jbrlmxcsz	Ogre	ogre	BANK	1	15	scraper	2026-12-02 20:29:24.972
1823	bank:2h1jbrlmxcsz:1:troll	2h1jbrlmxcsz	Troll	troll	BANK	1	15	scraper	2026-12-02 20:29:24.972
1824	bank:2h1jbrlmxcsz:2:hydra	2h1jbrlmxcsz	Hydra	hydra	BANK	2	30	scraper	2026-12-02 20:29:24.972
1825	bank:2h1jbrlmxcsz:2:goblin	2h1jbrlmxcsz	Goblin	goblin	BANK	2	30	scraper	2026-12-02 20:29:24.972
1826	bank:2h1jbrlmxcsz:2:ghoul	2h1jbrlmxcsz	Ghoul	ghoul	BANK	2	30	scraper	2026-12-02 20:29:24.972
1827	bank:2h1jbrlmxcsz:2:gremlin	2h1jbrlmxcsz	Gremlin	gremlin	BANK	2	30	scraper	2026-12-02 20:29:24.972
1828	bank:2h1jbrlmxcsz:2:cthulhu	2h1jbrlmxcsz	Cthulhu	cthulhu	BANK	2	30	scraper	2026-12-02 20:29:24.972
1829	bank:2h1jbrlmxcsz:2:pennywise	2h1jbrlmxcsz	Pennywise	pennywise	BANK	2	30	scraper	2026-12-02 20:29:24.972
1830	bank:2h1jbrlmxcsz:2:predator	2h1jbrlmxcsz	Predator	predator	BANK	2	30	scraper	2026-12-02 20:29:24.972
1831	bank:2h1jbrlmxcsz:2:the blob	2h1jbrlmxcsz	The Blob	the blob	BANK	2	30	scraper	2026-12-02 20:29:24.972
1832	bank:2h1jbrlmxcsz:2:creature from the black lagoon	2h1jbrlmxcsz	Creature from the Black Lagoon	creature from the black lagoon	BANK	2	30	scraper	2026-12-02 20:29:24.972
1833	bank:2h1jbrlmxcsz:2:the wolf man	2h1jbrlmxcsz	The Wolf Man	the wolf man	BANK	2	30	scraper	2026-12-02 20:29:24.972
1834	bank:2h1jbrlmxcsz:3:manticore	2h1jbrlmxcsz	Manticore	manticore	BANK	3	60	scraper	2026-12-02 20:29:24.972
1835	bank:2h1jbrlmxcsz:3:behemoth	2h1jbrlmxcsz	Behemoth	behemoth	BANK	3	60	scraper	2026-12-02 20:29:24.972
1836	bank:2h1jbrlmxcsz:3:rodan	2h1jbrlmxcsz	Rodan	rodan	BANK	3	60	scraper	2026-12-02 20:29:24.972
1837	bank:2h1jbrlmxcsz:3:king ghidorah	2h1jbrlmxcsz	King Ghidorah	king ghidorah	BANK	3	60	scraper	2026-12-02 20:29:24.972
1838	bank:2h1jbrlmxcsz:3:mechagodzilla	2h1jbrlmxcsz	Mechagodzilla	mechagodzilla	BANK	3	60	scraper	2026-12-02 20:29:24.972
1839	bank:2h1jbrlmxcsz:3:gamera	2h1jbrlmxcsz	Gamera	gamera	BANK	3	60	scraper	2026-12-02 20:29:24.972
1840	bank:2h1jbrlmxcsz:3:graboid	2h1jbrlmxcsz	Graboid	graboid	BANK	3	60	scraper	2026-12-02 20:29:24.972
1841	bank:2h1jbrlmxcsz:3:rancor	2h1jbrlmxcsz	Rancor	rancor	BANK	3	60	scraper	2026-12-02 20:29:24.972
1842	bank:2h1jbrlmxcsz:3:sarlacc	2h1jbrlmxcsz	Sarlacc	sarlacc	BANK	3	60	scraper	2026-12-02 20:29:24.972
1843	bank:2h1jbrlmxcsz:3:wampa	2h1jbrlmxcsz	Wampa	wampa	BANK	3	60	scraper	2026-12-02 20:29:24.972
1844	bank:2h1jbrlmxcsz:4:tengu	2h1jbrlmxcsz	Tengu	tengu	BANK	4	85	scraper	2026-12-02 20:29:24.972
1845	bank:2h1jbrlmxcsz:4:nidhogg	2h1jbrlmxcsz	Nidhogg	nidhogg	BANK	4	85	scraper	2026-12-02 20:29:24.972
1846	bank:2h1jbrlmxcsz:4:echidna	2h1jbrlmxcsz	Echidna	echidna	BANK	4	85	scraper	2026-12-02 20:29:24.972
1847	bank:2h1jbrlmxcsz:4:tarasque	2h1jbrlmxcsz	Tarasque	tarasque	BANK	4	85	scraper	2026-12-02 20:29:24.972
1848	bank:2h1jbrlmxcsz:4:beast of gevaudan	2h1jbrlmxcsz	Beast of Gévaudan	beast of gevaudan	BANK	4	85	scraper	2026-12-02 20:29:24.972
1849	bank:2h1jbrlmxcsz:4:mokele mbembe	2h1jbrlmxcsz	Mokele-mbembe	mokele mbembe	BANK	4	85	scraper	2026-12-02 20:29:24.972
1850	bank:2h1jbrlmxcsz:4:champ	2h1jbrlmxcsz	Champ	champ	BANK	4	85	scraper	2026-12-02 20:29:24.972
1851	bank:2h1jbrlmxcsz:4:flatwoods monster	2h1jbrlmxcsz	Flatwoods Monster	flatwoods monster	BANK	4	85	scraper	2026-12-02 20:29:24.972
1852	bank:2h1jbrlmxcsz:4:dover demon	2h1jbrlmxcsz	Dover Demon	dover demon	BANK	4	85	scraper	2026-12-02 20:29:24.972
1853	bank:2h1jbrlmxcsz:4:displacer beast	2h1jbrlmxcsz	Displacer Beast	displacer beast	BANK	4	85	scraper	2026-12-02 20:29:24.972
1854	bank:2h1jbrlmxcsz:5:penanggalan	2h1jbrlmxcsz	Penanggalan	penanggalan	BANK	5	100	scraper	2026-12-02 20:29:24.972
1855	bank:2h1jbrlmxcsz:5:jorogumo	2h1jbrlmxcsz	Jorogumo	jorogumo	BANK	5	100	scraper	2026-12-02 20:29:24.972
1856	bank:2h1jbrlmxcsz:5:taotie	2h1jbrlmxcsz	Taotie	taotie	BANK	5	100	scraper	2026-12-02 20:29:24.972
1857	bank:2h1jbrlmxcsz:5:squonk	2h1jbrlmxcsz	Squonk	squonk	BANK	5	100	scraper	2026-12-02 20:29:24.972
1858	bank:2h1jbrlmxcsz:5:snallygaster	2h1jbrlmxcsz	Snallygaster	snallygaster	BANK	5	100	scraper	2026-12-02 20:29:24.972
1859	bank:2h1jbrlmxcsz:5:hidebehind	2h1jbrlmxcsz	Hidebehind	hidebehind	BANK	5	100	scraper	2026-12-02 20:29:24.972
1860	bank:2h1jbrlmxcsz:5:fresno nightcrawler	2h1jbrlmxcsz	Fresno Nightcrawler	fresno nightcrawler	BANK	5	100	scraper	2026-12-02 20:29:24.972
1861	bank:2h1jbrlmxcsz:5:popobawa	2h1jbrlmxcsz	Popobawa	popobawa	BANK	5	100	scraper	2026-12-02 20:29:24.972
1862	bank:2h1jbrlmxcsz:5:ahuizotl	2h1jbrlmxcsz	Ahuizotl	ahuizotl	BANK	5	100	scraper	2026-12-02 20:29:24.972
1863	bank:2h1jbrlmxcsz:5:camazotz	2h1jbrlmxcsz	Camazotz	camazotz	BANK	5	100	scraper	2026-12-02 20:29:24.972
1864	bank:2zt1mhz9utlk:0:india	2zt1mhz9utlk	India	india	BANK	0	10	scraper	2026-12-02 20:29:25.967
1865	bank:2zt1mhz9utlk:0:pakistan	2zt1mhz9utlk	Pakistan	pakistan	BANK	0	10	scraper	2026-12-02 20:29:25.967
1866	bank:2zt1mhz9utlk:0:ireland	2zt1mhz9utlk	Ireland	ireland	BANK	0	10	scraper	2026-12-02 20:29:25.967
1867	bank:2zt1mhz9utlk:0:israel	2zt1mhz9utlk	Israel	israel	BANK	0	10	scraper	2026-12-02 20:29:25.967
1868	bank:2zt1mhz9utlk:0:nigeria	2zt1mhz9utlk	Nigeria	nigeria	BANK	0	10	scraper	2026-12-02 20:29:25.967
1869	bank:2zt1mhz9utlk:0:kenya	2zt1mhz9utlk	Kenya	kenya	BANK	0	10	scraper	2026-12-02 20:29:25.967
1870	bank:2zt1mhz9utlk:0:jamaica	2zt1mhz9utlk	Jamaica	jamaica	BANK	0	10	scraper	2026-12-02 20:29:25.967
1871	bank:2zt1mhz9utlk:0:philippines	2zt1mhz9utlk	Philippines	philippines	BANK	0	10	scraper	2026-12-02 20:29:25.967
1872	bank:2zt1mhz9utlk:0:ukraine	2zt1mhz9utlk	Ukraine	ukraine	BANK	0	10	scraper	2026-12-02 20:29:25.967
1873	bank:2zt1mhz9utlk:1:poland	2zt1mhz9utlk	Poland	poland	BANK	1	15	scraper	2026-12-02 20:29:25.967
1874	bank:2zt1mhz9utlk:1:finland	2zt1mhz9utlk	Finland	finland	BANK	1	15	scraper	2026-12-02 20:29:25.967
1875	bank:2zt1mhz9utlk:1:ghana	2zt1mhz9utlk	Ghana	ghana	BANK	1	15	scraper	2026-12-02 20:29:25.967
1876	bank:2zt1mhz9utlk:1:bangladesh	2zt1mhz9utlk	Bangladesh	bangladesh	BANK	1	15	scraper	2026-12-02 20:29:25.967
1877	bank:2zt1mhz9utlk:1:algeria	2zt1mhz9utlk	Algeria	algeria	BANK	1	15	scraper	2026-12-02 20:29:25.967
1878	bank:2zt1mhz9utlk:1:vietnam	2zt1mhz9utlk	Vietnam	vietnam	BANK	1	15	scraper	2026-12-02 20:29:25.967
1879	bank:2zt1mhz9utlk:1:indonesia	2zt1mhz9utlk	Indonesia	indonesia	BANK	1	15	scraper	2026-12-02 20:29:25.967
1880	bank:2zt1mhz9utlk:1:egypt	2zt1mhz9utlk	Egypt	egypt	BANK	1	15	scraper	2026-12-02 20:29:25.967
1881	bank:2zt1mhz9utlk:1:zimbabwe	2zt1mhz9utlk	Zimbabwe	zimbabwe	BANK	1	15	scraper	2026-12-02 20:29:25.967
1882	bank:2zt1mhz9utlk:1:south korea	2zt1mhz9utlk	South Korea	south korea	BANK	1	15	scraper	2026-12-02 20:29:25.967
1883	bank:2zt1mhz9utlk:2:sri lanka	2zt1mhz9utlk	Sri Lanka	sri lanka	BANK	2	30	scraper	2026-12-02 20:29:25.967
1884	bank:2zt1mhz9utlk:2:myanmar	2zt1mhz9utlk	Myanmar	myanmar	BANK	2	30	scraper	2026-12-02 20:29:25.967
1885	bank:2zt1mhz9utlk:2:uganda	2zt1mhz9utlk	Uganda	uganda	BANK	2	30	scraper	2026-12-02 20:29:25.967
1886	bank:2zt1mhz9utlk:2:tanzania	2zt1mhz9utlk	Tanzania	tanzania	BANK	2	30	scraper	2026-12-02 20:29:25.967
1887	bank:2zt1mhz9utlk:2:zambia	2zt1mhz9utlk	Zambia	zambia	BANK	2	30	scraper	2026-12-02 20:29:25.967
1888	bank:2zt1mhz9utlk:2:botswana	2zt1mhz9utlk	Botswana	botswana	BANK	2	30	scraper	2026-12-02 20:29:25.967
1889	bank:2zt1mhz9utlk:2:namibia	2zt1mhz9utlk	Namibia	namibia	BANK	2	30	scraper	2026-12-02 20:29:25.967
1890	bank:2zt1mhz9utlk:2:angola	2zt1mhz9utlk	Angola	angola	BANK	2	30	scraper	2026-12-02 20:29:25.967
1891	bank:2zt1mhz9utlk:2:mozambique	2zt1mhz9utlk	Mozambique	mozambique	BANK	2	30	scraper	2026-12-02 20:29:25.967
1892	bank:2zt1mhz9utlk:2:morocco	2zt1mhz9utlk	Morocco	morocco	BANK	2	30	scraper	2026-12-02 20:29:25.967
1893	bank:2zt1mhz9utlk:3:north macedonia	2zt1mhz9utlk	North Macedonia	north macedonia	BANK	3	60	scraper	2026-12-02 20:29:25.967
1894	bank:2zt1mhz9utlk:3:moldova	2zt1mhz9utlk	Moldova	moldova	BANK	3	60	scraper	2026-12-02 20:29:25.967
1895	bank:2zt1mhz9utlk:3:albania	2zt1mhz9utlk	Albania	albania	BANK	3	60	scraper	2026-12-02 20:29:25.967
1896	bank:2zt1mhz9utlk:3:panama	2zt1mhz9utlk	Panama	panama	BANK	3	60	scraper	2026-12-02 20:29:25.967
1897	bank:2zt1mhz9utlk:3:bulgaria	2zt1mhz9utlk	Bulgaria	bulgaria	BANK	3	60	scraper	2026-12-02 20:29:25.967
1898	bank:2zt1mhz9utlk:3:mongolia	2zt1mhz9utlk	Mongolia	mongolia	BANK	3	60	scraper	2026-12-02 20:29:25.967
1899	bank:2zt1mhz9utlk:3:afghanistan	2zt1mhz9utlk	Afghanistan	afghanistan	BANK	3	60	scraper	2026-12-02 20:29:25.967
1900	bank:2zt1mhz9utlk:3:hungary	2zt1mhz9utlk	Hungary	hungary	BANK	3	60	scraper	2026-12-02 20:29:25.967
1901	bank:2zt1mhz9utlk:3:malawi	2zt1mhz9utlk	Malawi	malawi	BANK	3	60	scraper	2026-12-02 20:29:25.967
1902	bank:2zt1mhz9utlk:3:gambia	2zt1mhz9utlk	Gambia	gambia	BANK	3	60	scraper	2026-12-02 20:29:25.967
1903	bank:2zt1mhz9utlk:4:central african republic	2zt1mhz9utlk	Central African Republic	central african republic	BANK	4	85	scraper	2026-12-02 20:29:25.967
1904	bank:2zt1mhz9utlk:4:saint lucia	2zt1mhz9utlk	Saint Lucia	saint lucia	BANK	4	85	scraper	2026-12-02 20:29:25.967
1905	bank:2zt1mhz9utlk:5:guinea bissau	2zt1mhz9utlk	Guinea-Bissau	guinea bissau	BANK	5	100	scraper	2026-12-02 20:29:25.967
1906	bank:2zt1mhz9utlk:5:cape verde	2zt1mhz9utlk	Cape Verde	cape verde	BANK	5	100	scraper	2026-12-02 20:29:25.967
1907	bank:2zt1mhz9utlk:5:antigua and barbuda	2zt1mhz9utlk	Antigua and Barbuda	antigua and barbuda	BANK	5	100	scraper	2026-12-02 20:29:25.967
1908	bank:1awijnj1kyn0:0:straw	1awijnj1kyn0	Straw	straw	BANK	0	10	scraper	2026-12-02 20:29:26.868
1909	bank:1awijnj1kyn0:0:pipe	1awijnj1kyn0	Pipe	pipe	BANK	0	10	scraper	2026-12-02 20:29:26.868
1910	bank:1awijnj1kyn0:0:tube	1awijnj1kyn0	Tube	tube	BANK	0	10	scraper	2026-12-02 20:29:26.868
1911	bank:1awijnj1kyn0:0:bottle	1awijnj1kyn0	Bottle	bottle	BANK	0	10	scraper	2026-12-02 20:29:26.868
1912	bank:1awijnj1kyn0:0:cup	1awijnj1kyn0	Cup	cup	BANK	0	10	scraper	2026-12-02 20:29:26.868
1913	bank:1awijnj1kyn0:0:glass bottle	1awijnj1kyn0	Glass Bottle	glass bottle	BANK	0	10	scraper	2026-12-02 20:29:26.868
1914	bank:1awijnj1kyn0:1:can	1awijnj1kyn0	Can	can	BANK	1	15	scraper	2026-12-02 20:29:26.868
1915	bank:1awijnj1kyn0:1:mug	1awijnj1kyn0	Mug	mug	BANK	1	15	scraper	2026-12-02 20:29:26.868
1916	bank:1awijnj1kyn0:1:vase	1awijnj1kyn0	Vase	vase	BANK	1	15	scraper	2026-12-02 20:29:26.868
1917	bank:1awijnj1kyn0:1:bucket	1awijnj1kyn0	Bucket	bucket	BANK	1	15	scraper	2026-12-02 20:29:26.868
1918	bank:1awijnj1kyn0:1:barrel	1awijnj1kyn0	Barrel	barrel	BANK	1	15	scraper	2026-12-02 20:29:26.868
1919	bank:1awijnj1kyn0:1:drum	1awijnj1kyn0	Drum	drum	BANK	1	15	scraper	2026-12-02 20:29:26.868
1920	bank:1awijnj1kyn0:1:jar	1awijnj1kyn0	Jar	jar	BANK	1	15	scraper	2026-12-02 20:29:26.868
1921	bank:1awijnj1kyn0:1:balloon	1awijnj1kyn0	Balloon	balloon	BANK	1	15	scraper	2026-12-02 20:29:26.868
1922	bank:1awijnj1kyn0:1:thermos	1awijnj1kyn0	Thermos	thermos	BANK	1	15	scraper	2026-12-02 20:29:26.868
1923	bank:1awijnj1kyn0:1:mailbox	1awijnj1kyn0	Mailbox	mailbox	BANK	1	15	scraper	2026-12-02 20:29:26.868
1924	bank:1awijnj1kyn0:2:tunnel	1awijnj1kyn0	Tunnel	tunnel	BANK	2	30	scraper	2026-12-02 20:29:26.868
1925	bank:1awijnj1kyn0:2:cave	1awijnj1kyn0	Cave	cave	BANK	2	30	scraper	2026-12-02 20:29:26.868
1926	bank:1awijnj1kyn0:2:canister	1awijnj1kyn0	Canister	canister	BANK	2	30	scraper	2026-12-02 20:29:26.868
1927	bank:1awijnj1kyn0:2:flute	1awijnj1kyn0	Flute	flute	BANK	2	30	scraper	2026-12-02 20:29:26.868
1928	bank:1awijnj1kyn0:2:clarinet	1awijnj1kyn0	Clarinet	clarinet	BANK	2	30	scraper	2026-12-02 20:29:26.868
1929	bank:1awijnj1kyn0:2:trumpet	1awijnj1kyn0	Trumpet	trumpet	BANK	2	30	scraper	2026-12-02 20:29:26.868
1930	bank:1awijnj1kyn0:2:trombone	1awijnj1kyn0	Trombone	trombone	BANK	2	30	scraper	2026-12-02 20:29:26.868
1931	bank:1awijnj1kyn0:2:recorder	1awijnj1kyn0	Recorder	recorder	BANK	2	30	scraper	2026-12-02 20:29:26.868
1932	bank:1awijnj1kyn0:2:ocarina	1awijnj1kyn0	Ocarina	ocarina	BANK	2	30	scraper	2026-12-02 20:29:26.868
1933	bank:1awijnj1kyn0:2:pringles can	1awijnj1kyn0	Pringles Can	pringles can	BANK	2	30	scraper	2026-12-02 20:29:26.868
1934	bank:1awijnj1kyn0:3:rolling pin	1awijnj1kyn0	Rolling Pin	rolling pin	BANK	3	60	scraper	2026-12-02 20:29:26.868
1935	bank:1awijnj1kyn0:3:lighthouse	1awijnj1kyn0	Lighthouse	lighthouse	BANK	3	60	scraper	2026-12-02 20:29:26.868
1936	bank:1awijnj1kyn0:3:column	1awijnj1kyn0	Column	column	BANK	3	60	scraper	2026-12-02 20:29:26.868
1937	bank:1awijnj1kyn0:3:chimney	1awijnj1kyn0	Chimney	chimney	BANK	3	60	scraper	2026-12-02 20:29:26.868
1938	bank:1awijnj1kyn0:3:well	1awijnj1kyn0	Well	well	BANK	3	60	scraper	2026-12-02 20:29:26.868
1939	bank:1awijnj1kyn0:3:pipe cleaner	1awijnj1kyn0	Pipe Cleaner	pipe cleaner	BANK	3	60	scraper	2026-12-02 20:29:26.868
1940	bank:1awijnj1kyn0:3:golf club	1awijnj1kyn0	Golf Club	golf club	BANK	3	60	scraper	2026-12-02 20:29:26.868
1941	bank:1awijnj1kyn0:3:pool cue	1awijnj1kyn0	Pool Cue	pool cue	BANK	3	60	scraper	2026-12-02 20:29:26.868
1942	bank:1awijnj1kyn0:3:fishing rod	1awijnj1kyn0	Fishing Rod	fishing rod	BANK	3	60	scraper	2026-12-02 20:29:26.868
1943	bank:1awijnj1kyn0:3:walking stick	1awijnj1kyn0	Walking Stick	walking stick	BANK	3	60	scraper	2026-12-02 20:29:26.868
2296	bank:110q8g1g5dap:0:scale	110q8g1g5dap	Scale	scale	BANK	0	10	scraper	2026-12-02 20:30:41.553
1944	bank:1awijnj1kyn0:4:fiberglass tube	1awijnj1kyn0	Fiberglass Tube	fiberglass tube	BANK	4	85	scraper	2026-12-02 20:29:26.868
1945	bank:1awijnj1kyn0:4:pvc pipe	1awijnj1kyn0	PVC Pipe	pvc pipe	BANK	4	85	scraper	2026-12-02 20:29:26.868
1946	bank:1awijnj1kyn0:4:copper pipe	1awijnj1kyn0	Copper Pipe	copper pipe	BANK	4	85	scraper	2026-12-02 20:29:26.868
1947	bank:1awijnj1kyn0:4:lead pipe	1awijnj1kyn0	Lead Pipe	lead pipe	BANK	4	85	scraper	2026-12-02 20:29:26.868
1948	bank:1awijnj1kyn0:4:tin whistle	1awijnj1kyn0	Tin Whistle	tin whistle	BANK	4	85	scraper	2026-12-02 20:29:26.868
1949	bank:1awijnj1kyn0:4:tin whistle body	1awijnj1kyn0	Tin Whistle Body	tin whistle body	BANK	4	85	scraper	2026-12-02 20:29:26.868
1950	bank:1awijnj1kyn0:4:shawm	1awijnj1kyn0	Shawm	shawm	BANK	4	85	scraper	2026-12-02 20:29:26.868
1951	bank:1awijnj1kyn0:4:krummhorn	1awijnj1kyn0	Krummhorn	krummhorn	BANK	4	85	scraper	2026-12-02 20:29:26.868
1952	bank:1awijnj1kyn0:4:serpent	1awijnj1kyn0	Serpent	serpent	BANK	4	85	scraper	2026-12-02 20:29:26.868
1953	bank:1awijnj1kyn0:4:cornet	1awijnj1kyn0	Cornet	cornet	BANK	4	85	scraper	2026-12-02 20:29:26.868
1954	bank:1awijnj1kyn0:5:fipple flute	1awijnj1kyn0	Fipple Flute	fipple flute	BANK	5	100	scraper	2026-12-02 20:29:26.868
1955	bank:1awijnj1kyn0:5:hollow rivet	1awijnj1kyn0	Hollow Rivet	hollow rivet	BANK	5	100	scraper	2026-12-02 20:29:26.868
1956	bank:1awijnj1kyn0:5:hollow needle	1awijnj1kyn0	Hollow Needle	hollow needle	BANK	5	100	scraper	2026-12-02 20:29:26.868
1957	bank:1awijnj1kyn0:5:stent	1awijnj1kyn0	Stent	stent	BANK	5	100	scraper	2026-12-02 20:29:26.868
1958	bank:1awijnj1kyn0:5:catheter	1awijnj1kyn0	Catheter	catheter	BANK	5	100	scraper	2026-12-02 20:29:26.868
1959	bank:1awijnj1kyn0:5:bronchoscope	1awijnj1kyn0	Bronchoscope	bronchoscope	BANK	5	100	scraper	2026-12-02 20:29:26.868
1960	bank:1awijnj1kyn0:5:lumen	1awijnj1kyn0	Lumen	lumen	BANK	5	100	scraper	2026-12-02 20:29:26.868
1961	bank:1awijnj1kyn0:5:medullary cavity	1awijnj1kyn0	Medullary Cavity	medullary cavity	BANK	5	100	scraper	2026-12-02 20:29:26.868
1962	bank:zs166wfhiuzw:0:patrick star	zs166wfhiuzw	Patrick Star	patrick star	BANK	0	10	scraper	2026-12-02 20:29:27.819
1963	bank:zs166wfhiuzw:0:robin	zs166wfhiuzw	Robin	robin	BANK	0	10	scraper	2026-12-02 20:29:27.819
1964	bank:zs166wfhiuzw:0:barney rubble	zs166wfhiuzw	Barney Rubble	barney rubble	BANK	0	10	scraper	2026-12-02 20:29:27.819
1965	bank:zs166wfhiuzw:0:milhouse	zs166wfhiuzw	Milhouse	milhouse	BANK	0	10	scraper	2026-12-02 20:29:27.819
1966	bank:zs166wfhiuzw:0:dwight schrute	zs166wfhiuzw	Dwight Schrute	dwight schrute	BANK	0	10	scraper	2026-12-02 20:29:27.819
1967	bank:zs166wfhiuzw:0:jesse pinkman	zs166wfhiuzw	Jesse Pinkman	jesse pinkman	BANK	0	10	scraper	2026-12-02 20:29:27.819
1968	bank:zs166wfhiuzw:0:joey tribbiani	zs166wfhiuzw	Joey Tribbiani	joey tribbiani	BANK	0	10	scraper	2026-12-02 20:29:27.819
1969	bank:zs166wfhiuzw:0:watson	zs166wfhiuzw	Watson	watson	BANK	0	10	scraper	2026-12-02 20:29:27.819
1970	bank:zs166wfhiuzw:0:chandler bing	zs166wfhiuzw	Chandler Bing	chandler bing	BANK	0	10	scraper	2026-12-02 20:29:27.819
1971	bank:zs166wfhiuzw:1:kramer	zs166wfhiuzw	Kramer	kramer	BANK	1	15	scraper	2026-12-02 20:29:27.819
1972	bank:zs166wfhiuzw:1:george costanza	zs166wfhiuzw	George Costanza	george costanza	BANK	1	15	scraper	2026-12-02 20:29:27.819
1973	bank:zs166wfhiuzw:1:ethel mertz	zs166wfhiuzw	Ethel Mertz	ethel mertz	BANK	1	15	scraper	2026-12-02 20:29:27.819
1974	bank:zs166wfhiuzw:1:tonto	zs166wfhiuzw	Tonto	tonto	BANK	1	15	scraper	2026-12-02 20:29:27.819
1975	bank:zs166wfhiuzw:1:ron stoppable	zs166wfhiuzw	Ron Stoppable	ron stoppable	BANK	1	15	scraper	2026-12-02 20:29:27.819
1976	bank:zs166wfhiuzw:1:barney stinson	zs166wfhiuzw	Barney Stinson	barney stinson	BANK	1	15	scraper	2026-12-02 20:29:27.819
1977	bank:zs166wfhiuzw:1:turk	zs166wfhiuzw	Turk	turk	BANK	1	15	scraper	2026-12-02 20:29:27.819
1978	bank:zs166wfhiuzw:1:scooby doo	zs166wfhiuzw	Scooby-Doo	scooby doo	BANK	1	15	scraper	2026-12-02 20:29:27.819
1979	bank:zs166wfhiuzw:1:shaggy	zs166wfhiuzw	Shaggy	shaggy	BANK	1	15	scraper	2026-12-02 20:29:27.819
1980	bank:zs166wfhiuzw:1:pikachu	zs166wfhiuzw	Pikachu	pikachu	BANK	1	15	scraper	2026-12-02 20:29:27.819
1981	bank:zs166wfhiuzw:2:tails	zs166wfhiuzw	Tails	tails	BANK	2	30	scraper	2026-12-02 20:29:27.819
1982	bank:zs166wfhiuzw:2:boo boo	zs166wfhiuzw	Boo-Boo	boo boo	BANK	2	30	scraper	2026-12-02 20:29:27.819
1983	bank:zs166wfhiuzw:2:waylon smithers	zs166wfhiuzw	Waylon Smithers	waylon smithers	BANK	2	30	scraper	2026-12-02 20:29:27.819
1984	bank:zs166wfhiuzw:2:butters	zs166wfhiuzw	Butters	butters	BANK	2	30	scraper	2026-12-02 20:29:27.819
1985	bank:zs166wfhiuzw:2:kenny mccormick	zs166wfhiuzw	Kenny McCormick	kenny mccormick	BANK	2	30	scraper	2026-12-02 20:29:27.819
1986	bank:zs166wfhiuzw:2:kyle broflovski	zs166wfhiuzw	Kyle Broflovski	kyle broflovski	BANK	2	30	scraper	2026-12-02 20:29:27.819
1987	bank:zs166wfhiuzw:2:brian griffin	zs166wfhiuzw	Brian Griffin	brian griffin	BANK	2	30	scraper	2026-12-02 20:29:27.819
1988	bank:zs166wfhiuzw:2:ferb	zs166wfhiuzw	Ferb	ferb	BANK	2	30	scraper	2026-12-02 20:29:27.819
1989	bank:zs166wfhiuzw:2:chuckie finster	zs166wfhiuzw	Chuckie Finster	chuckie finster	BANK	2	30	scraper	2026-12-02 20:29:27.819
1990	bank:zs166wfhiuzw:2:sokka	zs166wfhiuzw	Sokka	sokka	BANK	2	30	scraper	2026-12-02 20:29:27.819
1991	bank:zs166wfhiuzw:3:lenny leonard	zs166wfhiuzw	Lenny Leonard	lenny leonard	BANK	3	60	scraper	2026-12-02 20:29:27.819
1992	bank:zs166wfhiuzw:3:carl carlson	zs166wfhiuzw	Carl Carlson	carl carlson	BANK	3	60	scraper	2026-12-02 20:29:27.819
1993	bank:zs166wfhiuzw:3:barney gumble	zs166wfhiuzw	Barney Gumble	barney gumble	BANK	3	60	scraper	2026-12-02 20:29:27.819
1994	bank:zs166wfhiuzw:3:todd chavez	zs166wfhiuzw	Todd Chavez	todd chavez	BANK	3	60	scraper	2026-12-02 20:29:27.819
1995	bank:zs166wfhiuzw:3:gerald johanssen	zs166wfhiuzw	Gerald Johanssen	gerald johanssen	BANK	3	60	scraper	2026-12-02 20:29:27.819
1996	bank:zs166wfhiuzw:3:skeeter valentine	zs166wfhiuzw	Skeeter Valentine	skeeter valentine	BANK	3	60	scraper	2026-12-02 20:29:27.819
1997	bank:zs166wfhiuzw:3:sheen estevez	zs166wfhiuzw	Sheen Estevez	sheen estevez	BANK	3	60	scraper	2026-12-02 20:29:27.819
1998	bank:zs166wfhiuzw:3:carl wheezer	zs166wfhiuzw	Carl Wheezer	carl wheezer	BANK	3	60	scraper	2026-12-02 20:29:27.819
1999	bank:zs166wfhiuzw:3:darwin watterson	zs166wfhiuzw	Darwin Watterson	darwin watterson	BANK	3	60	scraper	2026-12-02 20:29:27.819
2000	bank:zs166wfhiuzw:3:penfold	zs166wfhiuzw	Penfold	penfold	BANK	3	60	scraper	2026-12-02 20:29:27.819
2001	bank:zs166wfhiuzw:4:baljeet	zs166wfhiuzw	Baljeet	baljeet	BANK	4	85	scraper	2026-12-02 20:29:27.819
2002	bank:zs166wfhiuzw:4:buford	zs166wfhiuzw	Buford	buford	BANK	4	85	scraper	2026-12-02 20:29:27.819
2003	bank:zs166wfhiuzw:4:tucker foley	zs166wfhiuzw	Tucker Foley	tucker foley	BANK	4	85	scraper	2026-12-02 20:29:27.819
2004	bank:zs166wfhiuzw:4:chloe sullivan	zs166wfhiuzw	Chloe Sullivan	chloe sullivan	BANK	4	85	scraper	2026-12-02 20:29:27.819
2005	bank:zs166wfhiuzw:4:john diggle	zs166wfhiuzw	John Diggle	john diggle	BANK	4	85	scraper	2026-12-02 20:29:27.819
2006	bank:zs166wfhiuzw:4:ralph malph	zs166wfhiuzw	Ralph Malph	ralph malph	BANK	4	85	scraper	2026-12-02 20:29:27.819
2007	bank:zs166wfhiuzw:4:lenny and squiggy	zs166wfhiuzw	Lenny and Squiggy	lenny and squiggy	BANK	4	85	scraper	2026-12-02 20:29:27.819
2008	bank:zs166wfhiuzw:4:b j hunnicutt	zs166wfhiuzw	B.J. Hunnicutt	b j hunnicutt	BANK	4	85	scraper	2026-12-02 20:29:27.819
2009	bank:zs166wfhiuzw:4:six	zs166wfhiuzw	Six	six	BANK	4	85	scraper	2026-12-02 20:29:27.819
2010	bank:zs166wfhiuzw:4:roger sterling	zs166wfhiuzw	Roger Sterling	roger sterling	BANK	4	85	scraper	2026-12-02 20:29:27.819
2011	bank:zs166wfhiuzw:5:iolaus	zs166wfhiuzw	Iolaus	iolaus	BANK	5	100	scraper	2026-12-02 20:29:27.819
2012	bank:zs166wfhiuzw:5:kevin keller	zs166wfhiuzw	Kevin Keller	kevin keller	BANK	5	100	scraper	2026-12-02 20:29:27.819
2013	bank:zs166wfhiuzw:5:tao xu	zs166wfhiuzw	Tao Xu	tao xu	BANK	5	100	scraper	2026-12-02 20:29:27.819
2014	bank:zs166wfhiuzw:5:jeremy usborne	zs166wfhiuzw	Jeremy Usborne	jeremy usborne	BANK	5	100	scraper	2026-12-02 20:29:27.819
2015	bank:fdts901xuxml:0:lake superior	fdts901xuxml	Lake Superior	lake superior	BANK	0	10	scraper	2026-12-02 20:29:28.84
2016	bank:fdts901xuxml:0:lake michigan	fdts901xuxml	Lake Michigan	lake michigan	BANK	0	10	scraper	2026-12-02 20:29:28.84
2017	bank:fdts901xuxml:0:gulf of mexico	fdts901xuxml	Gulf of Mexico	gulf of mexico	BANK	0	10	scraper	2026-12-02 20:29:28.84
2018	bank:fdts901xuxml:0:mississippi river	fdts901xuxml	Mississippi River	mississippi river	BANK	0	10	scraper	2026-12-02 20:29:28.84
2019	bank:fdts901xuxml:0:great lakes	fdts901xuxml	Great Lakes	great lakes	BANK	0	10	scraper	2026-12-02 20:29:28.84
2020	bank:fdts901xuxml:0:hudson bay	fdts901xuxml	Hudson Bay	hudson bay	BANK	0	10	scraper	2026-12-02 20:29:28.84
2021	bank:fdts901xuxml:1:lake erie	fdts901xuxml	Lake Erie	lake erie	BANK	1	15	scraper	2026-12-02 20:29:28.84
2022	bank:fdts901xuxml:1:lake huron	fdts901xuxml	Lake Huron	lake huron	BANK	1	15	scraper	2026-12-02 20:29:28.84
2023	bank:fdts901xuxml:1:lake ontario	fdts901xuxml	Lake Ontario	lake ontario	BANK	1	15	scraper	2026-12-02 20:29:28.84
2024	bank:fdts901xuxml:1:great salt lake	fdts901xuxml	Great Salt Lake	great salt lake	BANK	1	15	scraper	2026-12-02 20:29:28.84
2025	bank:fdts901xuxml:1:chesapeake bay	fdts901xuxml	Chesapeake Bay	chesapeake bay	BANK	1	15	scraper	2026-12-02 20:29:28.84
2026	bank:fdts901xuxml:2:lake tahoe	fdts901xuxml	Lake Tahoe	lake tahoe	BANK	2	30	scraper	2026-12-02 20:29:28.84
2027	bank:fdts901xuxml:2:san francisco bay	fdts901xuxml	San Francisco Bay	san francisco bay	BANK	2	30	scraper	2026-12-02 20:29:28.84
2028	bank:fdts901xuxml:2:colorado river	fdts901xuxml	Colorado River	colorado river	BANK	2	30	scraper	2026-12-02 20:29:28.84
2029	bank:fdts901xuxml:2:rio grande	fdts901xuxml	Rio Grande	rio grande	BANK	2	30	scraper	2026-12-02 20:29:28.84
2030	bank:fdts901xuxml:2:missouri river	fdts901xuxml	Missouri River	missouri river	BANK	2	30	scraper	2026-12-02 20:29:28.84
2031	bank:fdts901xuxml:2:ohio river	fdts901xuxml	Ohio River	ohio river	BANK	2	30	scraper	2026-12-02 20:29:28.84
2032	bank:fdts901xuxml:2:columbia river	fdts901xuxml	Columbia River	columbia river	BANK	2	30	scraper	2026-12-02 20:29:28.84
2033	bank:fdts901xuxml:2:hudson river	fdts901xuxml	Hudson River	hudson river	BANK	2	30	scraper	2026-12-02 20:29:28.84
2034	bank:fdts901xuxml:2:bay of fundy	fdts901xuxml	Bay of Fundy	bay of fundy	BANK	2	30	scraper	2026-12-02 20:29:28.84
2035	bank:fdts901xuxml:2:puget sound	fdts901xuxml	Puget Sound	puget sound	BANK	2	30	scraper	2026-12-02 20:29:28.84
2036	bank:fdts901xuxml:3:great bear lake	fdts901xuxml	Great Bear Lake	great bear lake	BANK	3	60	scraper	2026-12-02 20:29:28.84
2037	bank:fdts901xuxml:3:great slave lake	fdts901xuxml	Great Slave Lake	great slave lake	BANK	3	60	scraper	2026-12-02 20:29:28.84
2038	bank:fdts901xuxml:3:gulf of st lawrence	fdts901xuxml	Gulf of St Lawrence	gulf of st lawrence	BANK	3	60	scraper	2026-12-02 20:29:28.84
2039	bank:fdts901xuxml:3:yukon river	fdts901xuxml	Yukon River	yukon river	BANK	3	60	scraper	2026-12-02 20:29:28.84
2040	bank:fdts901xuxml:3:mackenzie river	fdts901xuxml	Mackenzie River	mackenzie river	BANK	3	60	scraper	2026-12-02 20:29:28.84
2041	bank:fdts901xuxml:3:baffin bay	fdts901xuxml	Baffin Bay	baffin bay	BANK	3	60	scraper	2026-12-02 20:29:28.84
2042	bank:fdts901xuxml:3:bering strait	fdts901xuxml	Bering Strait	bering strait	BANK	3	60	scraper	2026-12-02 20:29:28.84
2043	bank:fdts901xuxml:3:beaufort sea	fdts901xuxml	Beaufort Sea	beaufort sea	BANK	3	60	scraper	2026-12-02 20:29:28.84
2044	bank:fdts901xuxml:3:gulf of alaska	fdts901xuxml	Gulf of Alaska	gulf of alaska	BANK	3	60	scraper	2026-12-02 20:29:28.84
2045	bank:fdts901xuxml:3:labrador sea	fdts901xuxml	Labrador Sea	labrador sea	BANK	3	60	scraper	2026-12-02 20:29:28.84
2046	bank:fdts901xuxml:4:davis strait	fdts901xuxml	Davis Strait	davis strait	BANK	4	85	scraper	2026-12-02 20:29:28.84
2047	bank:fdts901xuxml:4:hudson strait	fdts901xuxml	Hudson Strait	hudson strait	BANK	4	85	scraper	2026-12-02 20:29:28.84
2048	bank:fdts901xuxml:4:ungava bay	fdts901xuxml	Ungava Bay	ungava bay	BANK	4	85	scraper	2026-12-02 20:29:28.84
2049	bank:fdts901xuxml:4:foxe basin	fdts901xuxml	Foxe Basin	foxe basin	BANK	4	85	scraper	2026-12-02 20:29:28.84
2050	bank:fdts901xuxml:4:amundsen gulf	fdts901xuxml	Amundsen Gulf	amundsen gulf	BANK	4	85	scraper	2026-12-02 20:29:28.84
2051	bank:fdts901xuxml:4:coronation gulf	fdts901xuxml	Coronation Gulf	coronation gulf	BANK	4	85	scraper	2026-12-02 20:29:28.84
2052	bank:fdts901xuxml:4:lancaster sound	fdts901xuxml	Lancaster Sound	lancaster sound	BANK	4	85	scraper	2026-12-02 20:29:28.84
2053	bank:fdts901xuxml:4:cabot strait	fdts901xuxml	Cabot Strait	cabot strait	BANK	4	85	scraper	2026-12-02 20:29:28.84
2054	bank:fdts901xuxml:4:northumberland strait	fdts901xuxml	Northumberland Strait	northumberland strait	BANK	4	85	scraper	2026-12-02 20:29:28.84
2055	bank:fdts901xuxml:4:strait of belle isle	fdts901xuxml	Strait of Belle Isle	strait of belle isle	BANK	4	85	scraper	2026-12-02 20:29:28.84
2056	bank:fdts901xuxml:5:passamaquoddy bay	fdts901xuxml	Passamaquoddy Bay	passamaquoddy bay	BANK	5	100	scraper	2026-12-02 20:29:28.84
2057	bank:fdts901xuxml:5:lake patzcuaro	fdts901xuxml	Lake Pátzcuaro	lake patzcuaro	BANK	5	100	scraper	2026-12-02 20:29:28.84
2058	bank:fdts901xuxml:5:lake texcoco	fdts901xuxml	Lake Texcoco	lake texcoco	BANK	5	100	scraper	2026-12-02 20:29:28.84
2059	bank:fdts901xuxml:5:laguna madre	fdts901xuxml	Laguna Madre	laguna madre	BANK	5	100	scraper	2026-12-02 20:29:28.84
2060	bank:fdts901xuxml:5:gulf of fonseca	fdts901xuxml	Gulf of Fonseca	gulf of fonseca	BANK	5	100	scraper	2026-12-02 20:29:28.84
2061	bank:fdts901xuxml:5:reindeer lake	fdts901xuxml	Reindeer Lake	reindeer lake	BANK	5	100	scraper	2026-12-02 20:29:28.84
2062	bank:fdts901xuxml:5:lake winnipegosis	fdts901xuxml	Lake Winnipegosis	lake winnipegosis	BANK	5	100	scraper	2026-12-02 20:29:28.84
2063	bank:fdts901xuxml:5:lake mistassini	fdts901xuxml	Lake Mistassini	lake mistassini	BANK	5	100	scraper	2026-12-02 20:29:28.84
2064	bank:fdts901xuxml:5:pyramid lake	fdts901xuxml	Pyramid Lake	pyramid lake	BANK	5	100	scraper	2026-12-02 20:29:28.84
2065	bank:fdts901xuxml:5:lake sakakawea	fdts901xuxml	Lake Sakakawea	lake sakakawea	BANK	5	100	scraper	2026-12-02 20:29:28.84
2066	bank:2o312pqvmqvn:0:roman roads	2o312pqvmqvn	Roman Roads	roman roads	BANK	0	10	scraper	2026-12-02 20:29:29.794
2067	bank:2o312pqvmqvn:0:aqueduct	2o312pqvmqvn	Aqueduct	aqueduct	BANK	0	10	scraper	2026-12-02 20:29:29.794
2068	bank:2o312pqvmqvn:0:colosseum	2o312pqvmqvn	Colosseum	colosseum	BANK	0	10	scraper	2026-12-02 20:29:29.794
2069	bank:2o312pqvmqvn:1:roman concrete	2o312pqvmqvn	Roman Concrete	roman concrete	BANK	1	15	scraper	2026-12-02 20:29:29.794
2070	bank:2o312pqvmqvn:1:latin	2o312pqvmqvn	Latin	latin	BANK	1	15	scraper	2026-12-02 20:29:29.794
2071	bank:2o312pqvmqvn:2:julian calendar	2o312pqvmqvn	Julian Calendar	julian calendar	BANK	2	30	scraper	2026-12-02 20:29:29.794
2072	bank:2o312pqvmqvn:2:roman numerals	2o312pqvmqvn	Roman Numerals	roman numerals	BANK	2	30	scraper	2026-12-02 20:29:29.794
2073	bank:2o312pqvmqvn:2:arch	2o312pqvmqvn	Arch	arch	BANK	2	30	scraper	2026-12-02 20:29:29.794
2074	bank:2o312pqvmqvn:2:thermae	2o312pqvmqvn	Thermae	thermae	BANK	2	30	scraper	2026-12-02 20:29:29.794
2075	bank:2o312pqvmqvn:2:sewerage	2o312pqvmqvn	Sewerage	sewerage	BANK	2	30	scraper	2026-12-02 20:29:29.794
2076	bank:2o312pqvmqvn:2:gladiator	2o312pqvmqvn	Gladiator	gladiator	BANK	2	30	scraper	2026-12-02 20:29:29.794
2077	bank:2o312pqvmqvn:2:bridge	2o312pqvmqvn	Bridge	bridge	BANK	2	30	scraper	2026-12-02 20:29:29.794
2078	bank:2o312pqvmqvn:3:roman senate	2o312pqvmqvn	Roman Senate	roman senate	BANK	3	60	scraper	2026-12-02 20:29:29.794
2079	bank:2o312pqvmqvn:3:pantheon	2o312pqvmqvn	Pantheon	pantheon	BANK	3	60	scraper	2026-12-02 20:29:29.794
2080	bank:2o312pqvmqvn:3:hadrians wall	2o312pqvmqvn	Hadrian's Wall	hadrians wall	BANK	3	60	scraper	2026-12-02 20:29:29.794
2081	bank:2o312pqvmqvn:3:hypocaust	2o312pqvmqvn	Hypocaust	hypocaust	BANK	3	60	scraper	2026-12-02 20:29:29.794
2082	bank:2o312pqvmqvn:3:roman law	2o312pqvmqvn	Roman Law	roman law	BANK	3	60	scraper	2026-12-02 20:29:29.794
2083	bank:2o312pqvmqvn:3:dome	2o312pqvmqvn	Dome	dome	BANK	3	60	scraper	2026-12-02 20:29:29.794
2084	bank:2o312pqvmqvn:3:circus maximus	2o312pqvmqvn	Circus Maximus	circus maximus	BANK	3	60	scraper	2026-12-02 20:29:29.794
2085	bank:2o312pqvmqvn:3:romance languages	2o312pqvmqvn	Romance Languages	romance languages	BANK	3	60	scraper	2026-12-02 20:29:29.794
2086	bank:2o312pqvmqvn:4:july	2o312pqvmqvn	July	july	BANK	4	85	scraper	2026-12-02 20:29:29.794
2087	bank:2o312pqvmqvn:4:pont du gard	2o312pqvmqvn	Pont du Gard	pont du gard	BANK	4	85	scraper	2026-12-02 20:29:29.794
2088	bank:2o312pqvmqvn:4:saturnalia	2o312pqvmqvn	Saturnalia	saturnalia	BANK	4	85	scraper	2026-12-02 20:29:29.794
2089	bank:2o312pqvmqvn:5:acta diurna	2o312pqvmqvn	Acta Diurna	acta diurna	BANK	5	100	scraper	2026-12-02 20:29:29.794
2090	bank:2o312pqvmqvn:5:insula	2o312pqvmqvn	Insula	insula	BANK	5	100	scraper	2026-12-02 20:29:29.794
2091	bank:121jfkvlxzbj:0:car	121jfkvlxzbj	Car	car	BANK	0	10	scraper	2026-12-02 20:30:37.875
2092	bank:121jfkvlxzbj:0:bicycle	121jfkvlxzbj	Bicycle	bicycle	BANK	0	10	scraper	2026-12-02 20:30:37.875
2093	bank:121jfkvlxzbj:0:bus	121jfkvlxzbj	Bus	bus	BANK	0	10	scraper	2026-12-02 20:30:37.875
2094	bank:121jfkvlxzbj:0:truck	121jfkvlxzbj	Truck	truck	BANK	0	10	scraper	2026-12-02 20:30:37.875
2095	bank:121jfkvlxzbj:0:motorcycle	121jfkvlxzbj	Motorcycle	motorcycle	BANK	0	10	scraper	2026-12-02 20:30:37.875
2096	bank:121jfkvlxzbj:1:skateboard	121jfkvlxzbj	Skateboard	skateboard	BANK	1	15	scraper	2026-12-02 20:30:37.875
2097	bank:121jfkvlxzbj:1:train	121jfkvlxzbj	Train	train	BANK	1	15	scraper	2026-12-02 20:30:37.875
2098	bank:121jfkvlxzbj:1:shopping cart	121jfkvlxzbj	Shopping Cart	shopping cart	BANK	1	15	scraper	2026-12-02 20:30:37.875
2099	bank:121jfkvlxzbj:1:wheelbarrow	121jfkvlxzbj	Wheelbarrow	wheelbarrow	BANK	1	15	scraper	2026-12-02 20:30:37.875
2100	bank:121jfkvlxzbj:1:roller skates	121jfkvlxzbj	Roller Skates	roller skates	BANK	1	15	scraper	2026-12-02 20:30:37.875
2101	bank:121jfkvlxzbj:1:tractor	121jfkvlxzbj	Tractor	tractor	BANK	1	15	scraper	2026-12-02 20:30:37.875
2102	bank:121jfkvlxzbj:1:wagon	121jfkvlxzbj	Wagon	wagon	BANK	1	15	scraper	2026-12-02 20:30:37.875
2103	bank:121jfkvlxzbj:1:suitcase	121jfkvlxzbj	Suitcase	suitcase	BANK	1	15	scraper	2026-12-02 20:30:37.875
2104	bank:121jfkvlxzbj:1:scooter	121jfkvlxzbj	Scooter	scooter	BANK	1	15	scraper	2026-12-02 20:30:37.875
2105	bank:121jfkvlxzbj:1:office chair	121jfkvlxzbj	Office Chair	office chair	BANK	1	15	scraper	2026-12-02 20:30:37.875
2106	bank:121jfkvlxzbj:2:lawn mower	121jfkvlxzbj	Lawn Mower	lawn mower	BANK	2	30	scraper	2026-12-02 20:30:37.875
2107	bank:121jfkvlxzbj:2:go kart	121jfkvlxzbj	Go Kart	go kart	BANK	2	30	scraper	2026-12-02 20:30:37.875
2108	bank:121jfkvlxzbj:2:ambulance	121jfkvlxzbj	Ambulance	ambulance	BANK	2	30	scraper	2026-12-02 20:30:37.875
2109	bank:121jfkvlxzbj:2:fire engine	121jfkvlxzbj	Fire Engine	fire engine	BANK	2	30	scraper	2026-12-02 20:30:37.875
2110	bank:121jfkvlxzbj:2:forklift	121jfkvlxzbj	Forklift	forklift	BANK	2	30	scraper	2026-12-02 20:30:37.875
2111	bank:121jfkvlxzbj:2:golf cart	121jfkvlxzbj	Golf Cart	golf cart	BANK	2	30	scraper	2026-12-02 20:30:37.875
2112	bank:121jfkvlxzbj:2:unicycle	121jfkvlxzbj	Unicycle	unicycle	BANK	2	30	scraper	2026-12-02 20:30:37.875
2113	bank:121jfkvlxzbj:2:tricycle	121jfkvlxzbj	Tricycle	tricycle	BANK	2	30	scraper	2026-12-02 20:30:37.875
2114	bank:121jfkvlxzbj:2:inline skates	121jfkvlxzbj	Inline Skates	inline skates	BANK	2	30	scraper	2026-12-02 20:30:37.875
2115	bank:121jfkvlxzbj:2:stroller	121jfkvlxzbj	Stroller	stroller	BANK	2	30	scraper	2026-12-02 20:30:37.875
2116	bank:121jfkvlxzbj:3:penny farthing	121jfkvlxzbj	Penny Farthing	penny farthing	BANK	3	60	scraper	2026-12-02 20:30:37.875
2117	bank:121jfkvlxzbj:3:rickshaw	121jfkvlxzbj	Rickshaw	rickshaw	BANK	3	60	scraper	2026-12-02 20:30:37.875
2118	bank:121jfkvlxzbj:3:tuk tuk	121jfkvlxzbj	Tuk Tuk	tuk tuk	BANK	3	60	scraper	2026-12-02 20:30:37.875
2119	bank:121jfkvlxzbj:3:chariot	121jfkvlxzbj	Chariot	chariot	BANK	3	60	scraper	2026-12-02 20:30:37.875
2120	bank:121jfkvlxzbj:3:stagecoach	121jfkvlxzbj	Stagecoach	stagecoach	BANK	3	60	scraper	2026-12-02 20:30:37.875
2121	bank:121jfkvlxzbj:3:covered wagon	121jfkvlxzbj	Covered Wagon	covered wagon	BANK	3	60	scraper	2026-12-02 20:30:37.875
2122	bank:121jfkvlxzbj:3:mine cart	121jfkvlxzbj	Mine Cart	mine cart	BANK	3	60	scraper	2026-12-02 20:30:37.875
2123	bank:121jfkvlxzbj:3:pizza cutter	121jfkvlxzbj	Pizza Cutter	pizza cutter	BANK	3	60	scraper	2026-12-02 20:30:37.875
2124	bank:121jfkvlxzbj:3:can opener	121jfkvlxzbj	Can Opener	can opener	BANK	3	60	scraper	2026-12-02 20:30:37.875
2125	bank:121jfkvlxzbj:3:computer mouse	121jfkvlxzbj	Computer Mouse	computer mouse	BANK	3	60	scraper	2026-12-02 20:30:37.875
2126	bank:121jfkvlxzbj:4:velocipede	121jfkvlxzbj	Velocipede	velocipede	BANK	4	85	scraper	2026-12-02 20:30:37.875
2127	bank:121jfkvlxzbj:4:draisine	121jfkvlxzbj	Draisine	draisine	BANK	4	85	scraper	2026-12-02 20:30:37.875
2128	bank:121jfkvlxzbj:4:handcar	121jfkvlxzbj	Handcar	handcar	BANK	4	85	scraper	2026-12-02 20:30:37.875
2129	bank:121jfkvlxzbj:4:landau	121jfkvlxzbj	Landau	landau	BANK	4	85	scraper	2026-12-02 20:30:37.875
2130	bank:121jfkvlxzbj:4:phaeton	121jfkvlxzbj	Phaeton	phaeton	BANK	4	85	scraper	2026-12-02 20:30:37.875
2131	bank:121jfkvlxzbj:4:hansom cab	121jfkvlxzbj	Hansom Cab	hansom cab	BANK	4	85	scraper	2026-12-02 20:30:37.875
2132	bank:121jfkvlxzbj:4:buckboard	121jfkvlxzbj	Buckboard	buckboard	BANK	4	85	scraper	2026-12-02 20:30:37.875
2133	bank:121jfkvlxzbj:4:dray	121jfkvlxzbj	Dray	dray	BANK	4	85	scraper	2026-12-02 20:30:37.875
2134	bank:121jfkvlxzbj:4:ox cart	121jfkvlxzbj	Ox Cart	ox cart	BANK	4	85	scraper	2026-12-02 20:30:37.875
2135	bank:121jfkvlxzbj:4:pedicab	121jfkvlxzbj	Pedicab	pedicab	BANK	4	85	scraper	2026-12-02 20:30:37.875
2136	bank:121jfkvlxzbj:5:tumbril	121jfkvlxzbj	Tumbril	tumbril	BANK	5	100	scraper	2026-12-02 20:30:37.875
2137	bank:121jfkvlxzbj:5:britzka	121jfkvlxzbj	Britzka	britzka	BANK	5	100	scraper	2026-12-02 20:30:37.875
2138	bank:121jfkvlxzbj:5:droshky	121jfkvlxzbj	Droshky	droshky	BANK	5	100	scraper	2026-12-02 20:30:37.875
2139	bank:121jfkvlxzbj:5:tarantass	121jfkvlxzbj	Tarantass	tarantass	BANK	5	100	scraper	2026-12-02 20:30:37.875
2140	bank:121jfkvlxzbj:5:quadriga	121jfkvlxzbj	Quadriga	quadriga	BANK	5	100	scraper	2026-12-02 20:30:37.875
2141	bank:121jfkvlxzbj:5:straddle carrier	121jfkvlxzbj	Straddle Carrier	straddle carrier	BANK	5	100	scraper	2026-12-02 20:30:37.875
2142	bank:121jfkvlxzbj:5:noria	121jfkvlxzbj	Noria	noria	BANK	5	100	scraper	2026-12-02 20:30:37.875
2143	bank:121jfkvlxzbj:5:treadwheel crane	121jfkvlxzbj	Treadwheel Crane	treadwheel crane	BANK	5	100	scraper	2026-12-02 20:30:37.875
2144	bank:121jfkvlxzbj:5:marshrutka	121jfkvlxzbj	Marshrutka	marshrutka	BANK	5	100	scraper	2026-12-02 20:30:37.875
2145	bank:121jfkvlxzbj:5:tracing wheel	121jfkvlxzbj	Tracing Wheel	tracing wheel	BANK	5	100	scraper	2026-12-02 20:30:37.875
2146	bank:1jptofpwjjny:0:comedy	1jptofpwjjny	Comedy	comedy	BANK	0	10	scraper	2026-12-02 20:30:38.678
2147	bank:1jptofpwjjny:0:horror	1jptofpwjjny	Horror	horror	BANK	0	10	scraper	2026-12-02 20:30:38.678
2148	bank:1jptofpwjjny:0:action	1jptofpwjjny	Action	action	BANK	0	10	scraper	2026-12-02 20:30:38.678
2149	bank:1jptofpwjjny:0:drama	1jptofpwjjny	Drama	drama	BANK	0	10	scraper	2026-12-02 20:30:38.678
2150	bank:1jptofpwjjny:0:romance	1jptofpwjjny	Romance	romance	BANK	0	10	scraper	2026-12-02 20:30:38.678
2151	bank:1jptofpwjjny:0:thriller	1jptofpwjjny	Thriller	thriller	BANK	0	10	scraper	2026-12-02 20:30:38.678
2152	bank:1jptofpwjjny:0:science fiction	1jptofpwjjny	Science Fiction	science fiction	BANK	0	10	scraper	2026-12-02 20:30:38.678
2153	bank:1jptofpwjjny:0:documentary	1jptofpwjjny	Documentary	documentary	BANK	0	10	scraper	2026-12-02 20:30:38.678
2154	bank:1jptofpwjjny:0:animation	1jptofpwjjny	Animation	animation	BANK	0	10	scraper	2026-12-02 20:30:38.678
2155	bank:1jptofpwjjny:0:western	1jptofpwjjny	Western	western	BANK	0	10	scraper	2026-12-02 20:30:38.678
2156	bank:1jptofpwjjny:1:fantasy	1jptofpwjjny	Fantasy	fantasy	BANK	1	15	scraper	2026-12-02 20:30:38.678
2157	bank:1jptofpwjjny:1:musical	1jptofpwjjny	Musical	musical	BANK	1	15	scraper	2026-12-02 20:30:38.678
2158	bank:1jptofpwjjny:2:mystery	1jptofpwjjny	Mystery	mystery	BANK	2	30	scraper	2026-12-02 20:30:38.678
2159	bank:1jptofpwjjny:2:adventure	1jptofpwjjny	Adventure	adventure	BANK	2	30	scraper	2026-12-02 20:30:38.678
2160	bank:1jptofpwjjny:2:crime	1jptofpwjjny	Crime	crime	BANK	2	30	scraper	2026-12-02 20:30:38.678
2161	bank:1jptofpwjjny:2:war	1jptofpwjjny	War	war	BANK	2	30	scraper	2026-12-02 20:30:38.678
2162	bank:1jptofpwjjny:2:historical	1jptofpwjjny	Historical	historical	BANK	2	30	scraper	2026-12-02 20:30:38.678
2163	bank:1jptofpwjjny:2:biopic	1jptofpwjjny	Biopic	biopic	BANK	2	30	scraper	2026-12-02 20:30:38.678
2164	bank:1jptofpwjjny:2:romantic comedy	1jptofpwjjny	Romantic Comedy	romantic comedy	BANK	2	30	scraper	2026-12-02 20:30:38.678
2165	bank:1jptofpwjjny:2:family	1jptofpwjjny	Family	family	BANK	2	30	scraper	2026-12-02 20:30:38.678
2166	bank:1jptofpwjjny:2:superhero	1jptofpwjjny	Superhero	superhero	BANK	2	30	scraper	2026-12-02 20:30:38.678
2167	bank:1jptofpwjjny:2:slasher	1jptofpwjjny	Slasher	slasher	BANK	2	30	scraper	2026-12-02 20:30:38.678
2168	bank:1jptofpwjjny:3:neo noir	1jptofpwjjny	Neo-Noir	neo noir	BANK	3	60	scraper	2026-12-02 20:30:38.678
2169	bank:1jptofpwjjny:3:spaghetti western	1jptofpwjjny	Spaghetti Western	spaghetti western	BANK	3	60	scraper	2026-12-02 20:30:38.678
2170	bank:1jptofpwjjny:3:space opera	1jptofpwjjny	Space Opera	space opera	BANK	3	60	scraper	2026-12-02 20:30:38.678
2171	bank:1jptofpwjjny:3:cyberpunk	1jptofpwjjny	Cyberpunk	cyberpunk	BANK	3	60	scraper	2026-12-02 20:30:38.678
2172	bank:1jptofpwjjny:3:steampunk	1jptofpwjjny	Steampunk	steampunk	BANK	3	60	scraper	2026-12-02 20:30:38.678
2173	bank:1jptofpwjjny:3:body horror	1jptofpwjjny	Body Horror	body horror	BANK	3	60	scraper	2026-12-02 20:30:38.678
2174	bank:1jptofpwjjny:3:found footage	1jptofpwjjny	Found Footage	found footage	BANK	3	60	scraper	2026-12-02 20:30:38.678
2175	bank:1jptofpwjjny:3:mockumentary	1jptofpwjjny	Mockumentary	mockumentary	BANK	3	60	scraper	2026-12-02 20:30:38.678
2176	bank:1jptofpwjjny:3:kaiju	1jptofpwjjny	Kaiju	kaiju	BANK	3	60	scraper	2026-12-02 20:30:38.678
2177	bank:1jptofpwjjny:3:wuxia	1jptofpwjjny	Wuxia	wuxia	BANK	3	60	scraper	2026-12-02 20:30:38.678
2178	bank:1jptofpwjjny:4:pinku eiga	1jptofpwjjny	Pinku Eiga	pinku eiga	BANK	4	85	scraper	2026-12-02 20:30:38.678
2179	bank:1jptofpwjjny:4:chanbara	1jptofpwjjny	Chanbara	chanbara	BANK	4	85	scraper	2026-12-02 20:30:38.678
2180	bank:1jptofpwjjny:4:jidaigeki	1jptofpwjjny	Jidaigeki	jidaigeki	BANK	4	85	scraper	2026-12-02 20:30:38.678
2181	bank:1jptofpwjjny:4:tokusatsu	1jptofpwjjny	Tokusatsu	tokusatsu	BANK	4	85	scraper	2026-12-02 20:30:38.678
2182	bank:1jptofpwjjny:4:sword and sandal	1jptofpwjjny	Sword and Sandal	sword and sandal	BANK	4	85	scraper	2026-12-02 20:30:38.678
2183	bank:1jptofpwjjny:4:sword and sorcery	1jptofpwjjny	Sword and Sorcery	sword and sorcery	BANK	4	85	scraper	2026-12-02 20:30:38.678
2184	bank:1jptofpwjjny:4:ozploitation	1jptofpwjjny	Ozploitation	ozploitation	BANK	4	85	scraper	2026-12-02 20:30:38.678
2185	bank:1jptofpwjjny:4:nordic noir	1jptofpwjjny	Nordic Noir	nordic noir	BANK	4	85	scraper	2026-12-02 20:30:38.678
2186	bank:1jptofpwjjny:4:kitchen sink drama	1jptofpwjjny	Kitchen Sink Drama	kitchen sink drama	BANK	4	85	scraper	2026-12-02 20:30:38.678
2187	bank:1jptofpwjjny:4:neorealism	1jptofpwjjny	Neorealism	neorealism	BANK	4	85	scraper	2026-12-02 20:30:38.678
2188	bank:1jptofpwjjny:5:poliziotteschi	1jptofpwjjny	Poliziotteschi	poliziotteschi	BANK	5	100	scraper	2026-12-02 20:30:38.678
2189	bank:1jptofpwjjny:5:nunsploitation	1jptofpwjjny	Nunsploitation	nunsploitation	BANK	5	100	scraper	2026-12-02 20:30:38.678
2190	bank:1jptofpwjjny:5:cinema verite	1jptofpwjjny	Cinema Verite	cinema verite	BANK	5	100	scraper	2026-12-02 20:30:38.678
2191	bank:1jptofpwjjny:5:direct cinema	1jptofpwjjny	Direct Cinema	direct cinema	BANK	5	100	scraper	2026-12-02 20:30:38.678
2192	bank:1jptofpwjjny:5:hyperlink cinema	1jptofpwjjny	Hyperlink Cinema	hyperlink cinema	BANK	5	100	scraper	2026-12-02 20:30:38.678
2193	bank:1jptofpwjjny:5:slow cinema	1jptofpwjjny	Slow Cinema	slow cinema	BANK	5	100	scraper	2026-12-02 20:30:38.678
2194	bank:1jptofpwjjny:5:shomingeki	1jptofpwjjny	Shomingeki	shomingeki	BANK	5	100	scraper	2026-12-02 20:30:38.678
2195	bank:1jptofpwjjny:5:telefoni bianchi	1jptofpwjjny	Telefoni Bianchi	telefoni bianchi	BANK	5	100	scraper	2026-12-02 20:30:38.678
2196	bank:1jptofpwjjny:5:heimatfilm	1jptofpwjjny	Heimatfilm	heimatfilm	BANK	5	100	scraper	2026-12-02 20:30:38.678
2197	bank:1jptofpwjjny:5:carsploitation	1jptofpwjjny	Carsploitation	carsploitation	BANK	5	100	scraper	2026-12-02 20:30:38.678
2198	bank:sxr9p1j00250:0:age	sxr9p1j00250	Age	age	BANK	0	10	scraper	2026-12-02 20:30:39.681
2199	bank:sxr9p1j00250:0:arm	sxr9p1j00250	Arm	arm	BANK	0	10	scraper	2026-12-02 20:30:39.681
2200	bank:sxr9p1j00250:0:arm length	sxr9p1j00250	Arm Length	arm length	BANK	0	10	scraper	2026-12-02 20:30:39.681
2201	bank:sxr9p1j00250:0:blood pressure	sxr9p1j00250	Blood Pressure	blood pressure	BANK	0	10	scraper	2026-12-02 20:30:39.681
2202	bank:sxr9p1j00250:0:body fat	sxr9p1j00250	Body Fat	body fat	BANK	0	10	scraper	2026-12-02 20:30:39.681
2203	bank:sxr9p1j00250:0:body temperature	sxr9p1j00250	Body Temperature	body temperature	BANK	0	10	scraper	2026-12-02 20:30:39.681
2204	bank:sxr9p1j00250:0:heart rate	sxr9p1j00250	Heart Rate	heart rate	BANK	0	10	scraper	2026-12-02 20:30:39.681
2205	bank:sxr9p1j00250:0:height	sxr9p1j00250	Height	height	BANK	0	10	scraper	2026-12-02 20:30:39.681
2206	bank:sxr9p1j00250:0:penis	sxr9p1j00250	Penis	penis	BANK	0	10	scraper	2026-12-02 20:30:39.681
2207	bank:sxr9p1j00250:0:penis length	sxr9p1j00250	Penis Length	penis length	BANK	0	10	scraper	2026-12-02 20:30:39.681
2208	bank:sxr9p1j00250:1:arm span	sxr9p1j00250	Arm Span	arm span	BANK	1	15	scraper	2026-12-02 20:30:39.681
2209	bank:sxr9p1j00250:1:blood sugar	sxr9p1j00250	Blood Sugar	blood sugar	BANK	1	15	scraper	2026-12-02 20:30:39.681
2210	bank:sxr9p1j00250:1:bmi	sxr9p1j00250	BMI	bmi	BANK	1	15	scraper	2026-12-02 20:30:39.681
2211	bank:sxr9p1j00250:1:cholesterol	sxr9p1j00250	Cholesterol	cholesterol	BANK	1	15	scraper	2026-12-02 20:30:39.681
2212	bank:sxr9p1j00250:1:dick	sxr9p1j00250	Dick	dick	BANK	1	15	scraper	2026-12-02 20:30:39.681
2213	bank:sxr9p1j00250:1:eyesight	sxr9p1j00250	Eyesight	eyesight	BANK	1	15	scraper	2026-12-02 20:30:39.681
2214	bank:sxr9p1j00250:1:hair	sxr9p1j00250	Hair	hair	BANK	1	15	scraper	2026-12-02 20:30:39.681
2215	bank:sxr9p1j00250:1:leg	sxr9p1j00250	Leg	leg	BANK	1	15	scraper	2026-12-02 20:30:39.681
2216	bank:sxr9p1j00250:1:pain level	sxr9p1j00250	Pain Level	pain level	BANK	1	15	scraper	2026-12-02 20:30:39.681
2217	bank:sxr9p1j00250:2:blood alcohol	sxr9p1j00250	Blood Alcohol	blood alcohol	BANK	2	30	scraper	2026-12-02 20:30:39.681
2218	bank:sxr9p1j00250:2:blood vessel diameter	sxr9p1j00250	Blood Vessel Diameter	blood vessel diameter	BANK	2	30	scraper	2026-12-02 20:30:39.681
2219	bank:sxr9p1j00250:2:bone density	sxr9p1j00250	Bone Density	bone density	BANK	2	30	scraper	2026-12-02 20:30:39.681
2220	bank:sxr9p1j00250:2:bust size	sxr9p1j00250	Bust Size	bust size	BANK	2	30	scraper	2026-12-02 20:30:39.681
2221	bank:sxr9p1j00250:2:feet	sxr9p1j00250	Feet	feet	BANK	2	30	scraper	2026-12-02 20:30:39.681
2222	bank:sxr9p1j00250:2:foot width	sxr9p1j00250	Foot Width	foot width	BANK	2	30	scraper	2026-12-02 20:30:39.681
2223	bank:sxr9p1j00250:3:40 yard dash time	sxr9p1j00250	40-Yard Dash Time	40 yard dash time	BANK	3	60	scraper	2026-12-02 20:30:39.681
2224	bank:sxr9p1j00250:3:cobb angle	sxr9p1j00250	Cobb Angle	cobb angle	BANK	3	60	scraper	2026-12-02 20:30:39.681
2225	bank:sxr9p1j00250:3:hearing frequency range	sxr9p1j00250	Hearing Frequency Range	hearing frequency range	BANK	3	60	scraper	2026-12-02 20:30:39.681
2226	bank:sxr9p1j00250:3:intracranial pressure	sxr9p1j00250	Intracranial Pressure	intracranial pressure	BANK	3	60	scraper	2026-12-02 20:30:39.681
2227	bank:sxr9p1j00250:3:lip thickness	sxr9p1j00250	Lip Thickness	lip thickness	BANK	3	60	scraper	2026-12-02 20:30:39.681
2228	bank:sxr9p1j00250:3:selenium	sxr9p1j00250	Selenium	selenium	BANK	3	60	scraper	2026-12-02 20:30:39.681
2229	bank:sxr9p1j00250:3:vitamin b3	sxr9p1j00250	Vitamin B3	vitamin b3	BANK	3	60	scraper	2026-12-02 20:30:39.681
2230	bank:sxr9p1j00250:4:erythropoietin	sxr9p1j00250	Erythropoietin	erythropoietin	BANK	4	85	scraper	2026-12-02 20:30:39.681
2231	bank:sxr9p1j00250:5:cyfra 21 1	sxr9p1j00250	CYFRA 21-1	cyfra 21 1	BANK	5	100	scraper	2026-12-02 20:30:39.681
2232	bank:sxr9p1j00250:5:femoral neck shaft angle	sxr9p1j00250	Femoral Neck–Shaft Angle	femoral neck shaft angle	BANK	5	100	scraper	2026-12-02 20:30:39.681
2233	bank:sxr9p1j00250:5:galectin 3	sxr9p1j00250	Galectin-3	galectin 3	BANK	5	100	scraper	2026-12-02 20:30:39.681
2234	bank:sxr9p1j00250:5:metanephrines	sxr9p1j00250	Metanephrines	metanephrines	BANK	5	100	scraper	2026-12-02 20:30:39.681
2235	bank:sxr9p1j00250:5:neurite length	sxr9p1j00250	Neurite Length	neurite length	BANK	5	100	scraper	2026-12-02 20:30:39.681
2236	bank:sxr9p1j00250:5:popliteal height	sxr9p1j00250	Popliteal Height	popliteal height	BANK	5	100	scraper	2026-12-02 20:30:39.681
2237	bank:sxr9p1j00250:5:sociosexuality	sxr9p1j00250	Sociosexuality	sociosexuality	BANK	5	100	scraper	2026-12-02 20:30:39.681
2238	bank:sxr9p1j00250:5:systemic vascular resistance	sxr9p1j00250	Systemic Vascular Resistance	systemic vascular resistance	BANK	5	100	scraper	2026-12-02 20:30:39.681
2239	bank:3mswyuyyct7e:0:democratic party	3mswyuyyct7e	Democratic Party	democratic party	BANK	0	10	scraper	2026-12-02 20:30:40.595
2240	bank:3mswyuyyct7e:0:republican party	3mswyuyyct7e	Republican Party	republican party	BANK	0	10	scraper	2026-12-02 20:30:40.595
2241	bank:3mswyuyyct7e:0:labour party	3mswyuyyct7e	Labour Party	labour party	BANK	0	10	scraper	2026-12-02 20:30:40.595
2242	bank:3mswyuyyct7e:0:conservative party	3mswyuyyct7e	Conservative Party	conservative party	BANK	0	10	scraper	2026-12-02 20:30:40.595
2243	bank:3mswyuyyct7e:0:green party	3mswyuyyct7e	Green Party	green party	BANK	0	10	scraper	2026-12-02 20:30:40.595
2244	bank:3mswyuyyct7e:0:libertarian party	3mswyuyyct7e	Libertarian Party	libertarian party	BANK	0	10	scraper	2026-12-02 20:30:40.595
2245	bank:3mswyuyyct7e:1:liberal democrats	3mswyuyyct7e	Liberal Democrats	liberal democrats	BANK	1	15	scraper	2026-12-02 20:30:40.595
2246	bank:3mswyuyyct7e:1:communist party	3mswyuyyct7e	Communist Party	communist party	BANK	1	15	scraper	2026-12-02 20:30:40.595
2247	bank:3mswyuyyct7e:1:nazi party	3mswyuyyct7e	Nazi Party	nazi party	BANK	1	15	scraper	2026-12-02 20:30:40.595
2248	bank:3mswyuyyct7e:1:whig party	3mswyuyyct7e	Whig Party	whig party	BANK	1	15	scraper	2026-12-02 20:30:40.595
2249	bank:3mswyuyyct7e:1:scottish national party	3mswyuyyct7e	Scottish National Party	scottish national party	BANK	1	15	scraper	2026-12-02 20:30:40.595
2250	bank:3mswyuyyct7e:1:reform uk	3mswyuyyct7e	Reform UK	reform uk	BANK	1	15	scraper	2026-12-02 20:30:40.595
2251	bank:3mswyuyyct7e:1:uk independence party	3mswyuyyct7e	UK Independence Party	uk independence party	BANK	1	15	scraper	2026-12-02 20:30:40.595
2252	bank:3mswyuyyct7e:1:liberal party	3mswyuyyct7e	Liberal Party	liberal party	BANK	1	15	scraper	2026-12-02 20:30:40.595
2253	bank:3mswyuyyct7e:1:socialist party	3mswyuyyct7e	Socialist Party	socialist party	BANK	1	15	scraper	2026-12-02 20:30:40.595
2254	bank:3mswyuyyct7e:2:federalist party	3mswyuyyct7e	Federalist Party	federalist party	BANK	2	30	scraper	2026-12-02 20:30:40.595
2255	bank:3mswyuyyct7e:2:democratic republican party	3mswyuyyct7e	Democratic-Republican Party	democratic republican party	BANK	2	30	scraper	2026-12-02 20:30:40.595
2256	bank:3mswyuyyct7e:2:sinn fein	3mswyuyyct7e	Sinn Féin	sinn fein	BANK	2	30	scraper	2026-12-02 20:30:40.595
2257	bank:3mswyuyyct7e:2:plaid cymru	3mswyuyyct7e	Plaid Cymru	plaid cymru	BANK	2	30	scraper	2026-12-02 20:30:40.595
2258	bank:3mswyuyyct7e:2:bull moose party	3mswyuyyct7e	Bull Moose Party	bull moose party	BANK	2	30	scraper	2026-12-02 20:30:40.595
2259	bank:3mswyuyyct7e:2:black panther party	3mswyuyyct7e	Black Panther Party	black panther party	BANK	2	30	scraper	2026-12-02 20:30:40.595
2260	bank:3mswyuyyct7e:2:new democratic party	3mswyuyyct7e	New Democratic Party	new democratic party	BANK	2	30	scraper	2026-12-02 20:30:40.595
2261	bank:3mswyuyyct7e:2:bloc quebecois	3mswyuyyct7e	Bloc Québécois	bloc quebecois	BANK	2	30	scraper	2026-12-02 20:30:40.595
2262	bank:3mswyuyyct7e:2:christian democratic union	3mswyuyyct7e	Christian Democratic Union	christian democratic union	BANK	2	30	scraper	2026-12-02 20:30:40.595
2263	bank:3mswyuyyct7e:2:social democratic party of germany	3mswyuyyct7e	Social Democratic Party of Germany	social democratic party of germany	BANK	2	30	scraper	2026-12-02 20:30:40.595
2264	bank:3mswyuyyct7e:3:know nothing party	3mswyuyyct7e	Know Nothing Party	know nothing party	BANK	3	60	scraper	2026-12-02 20:30:40.595
2265	bank:3mswyuyyct7e:3:free soil party	3mswyuyyct7e	Free Soil Party	free soil party	BANK	3	60	scraper	2026-12-02 20:30:40.595
2266	bank:3mswyuyyct7e:3:populist party	3mswyuyyct7e	Populist Party	populist party	BANK	3	60	scraper	2026-12-02 20:30:40.595
2267	bank:3mswyuyyct7e:3:constitution party	3mswyuyyct7e	Constitution Party	constitution party	BANK	3	60	scraper	2026-12-02 20:30:40.595
2268	bank:3mswyuyyct7e:3:dixiecrats	3mswyuyyct7e	Dixiecrats	dixiecrats	BANK	3	60	scraper	2026-12-02 20:30:40.595
2269	bank:3mswyuyyct7e:3:reform party	3mswyuyyct7e	Reform Party	reform party	BANK	3	60	scraper	2026-12-02 20:30:40.595
2270	bank:3mswyuyyct7e:3:democratic unionist party	3mswyuyyct7e	Democratic Unionist Party	democratic unionist party	BANK	3	60	scraper	2026-12-02 20:30:40.595
2271	bank:3mswyuyyct7e:3:parti quebecois	3mswyuyyct7e	Parti Québécois	parti quebecois	BANK	3	60	scraper	2026-12-02 20:30:40.595
2272	bank:3mswyuyyct7e:3:monster raving loony party	3mswyuyyct7e	Monster Raving Loony Party	monster raving loony party	BANK	3	60	scraper	2026-12-02 20:30:40.595
2273	bank:3mswyuyyct7e:3:british national party	3mswyuyyct7e	British National Party	british national party	BANK	3	60	scraper	2026-12-02 20:30:40.595
2274	bank:3mswyuyyct7e:4:prohibition party	3mswyuyyct7e	Prohibition Party	prohibition party	BANK	4	85	scraper	2026-12-02 20:30:40.595
2275	bank:3mswyuyyct7e:4:anti masonic party	3mswyuyyct7e	Anti-Masonic Party	anti masonic party	BANK	4	85	scraper	2026-12-02 20:30:40.595
2276	bank:3mswyuyyct7e:4:greenback party	3mswyuyyct7e	Greenback Party	greenback party	BANK	4	85	scraper	2026-12-02 20:30:40.595
2277	bank:3mswyuyyct7e:4:working families party	3mswyuyyct7e	Working Families Party	working families party	BANK	4	85	scraper	2026-12-02 20:30:40.595
2278	bank:3mswyuyyct7e:4:forward party	3mswyuyyct7e	Forward Party	forward party	BANK	4	85	scraper	2026-12-02 20:30:40.595
2279	bank:3mswyuyyct7e:4:peoples party of canada	3mswyuyyct7e	People's Party of Canada	peoples party of canada	BANK	4	85	scraper	2026-12-02 20:30:40.595
2280	bank:3mswyuyyct7e:4:social democratic party	3mswyuyyct7e	Social Democratic Party	social democratic party	BANK	4	85	scraper	2026-12-02 20:30:40.595
2281	bank:3mswyuyyct7e:4:alliance party	3mswyuyyct7e	Alliance Party	alliance party	BANK	4	85	scraper	2026-12-02 20:30:40.595
2282	bank:3mswyuyyct7e:4:ulster unionist party	3mswyuyyct7e	Ulster Unionist Party	ulster unionist party	BANK	4	85	scraper	2026-12-02 20:30:40.595
2283	bank:3mswyuyyct7e:4:social democratic and labour party	3mswyuyyct7e	Social Democratic and Labour Party	social democratic and labour party	BANK	4	85	scraper	2026-12-02 20:30:40.595
2284	bank:3mswyuyyct7e:5:liberty party	3mswyuyyct7e	Liberty Party	liberty party	BANK	5	100	scraper	2026-12-02 20:30:40.595
2285	bank:3mswyuyyct7e:5:peace and freedom party	3mswyuyyct7e	Peace and Freedom Party	peace and freedom party	BANK	5	100	scraper	2026-12-02 20:30:40.595
2286	bank:3mswyuyyct7e:5:kadima	3mswyuyyct7e	Kadima	kadima	BANK	5	100	scraper	2026-12-02 20:30:40.595
2287	bank:3mswyuyyct7e:5:yesh atid	3mswyuyyct7e	Yesh Atid	yesh atid	BANK	5	100	scraper	2026-12-02 20:30:40.595
2288	bank:3mswyuyyct7e:5:shas	3mswyuyyct7e	Shas	shas	BANK	5	100	scraper	2026-12-02 20:30:40.595
2289	bank:3mswyuyyct7e:5:trinamool congress	3mswyuyyct7e	Trinamool Congress	trinamool congress	BANK	5	100	scraper	2026-12-02 20:30:40.595
2290	bank:3mswyuyyct7e:5:komeito	3mswyuyyct7e	Komeito	komeito	BANK	5	100	scraper	2026-12-02 20:30:40.595
2291	bank:3mswyuyyct7e:5:people power party	3mswyuyyct7e	People Power Party	people power party	BANK	5	100	scraper	2026-12-02 20:30:40.595
2292	bank:3mswyuyyct7e:5:all progressives congress	3mswyuyyct7e	All Progressives Congress	all progressives congress	BANK	5	100	scraper	2026-12-02 20:30:40.595
2293	bank:3mswyuyyct7e:5:freedom and justice party	3mswyuyyct7e	Freedom and Justice Party	freedom and justice party	BANK	5	100	scraper	2026-12-02 20:30:40.595
2294	bank:110q8g1g5dap:0:ruler	110q8g1g5dap	Ruler	ruler	BANK	0	10	scraper	2026-12-02 20:30:41.553
2295	bank:110q8g1g5dap:0:tape measure	110q8g1g5dap	Tape Measure	tape measure	BANK	0	10	scraper	2026-12-02 20:30:41.553
2297	bank:110q8g1g5dap:0:thermometer	110q8g1g5dap	Thermometer	thermometer	BANK	0	10	scraper	2026-12-02 20:30:41.553
2298	bank:110q8g1g5dap:0:stopwatch	110q8g1g5dap	Stopwatch	stopwatch	BANK	0	10	scraper	2026-12-02 20:30:41.553
2299	bank:110q8g1g5dap:1:caliper	110q8g1g5dap	Caliper	caliper	BANK	1	15	scraper	2026-12-02 20:30:41.553
2300	bank:110q8g1g5dap:1:micrometer	110q8g1g5dap	Micrometer	micrometer	BANK	1	15	scraper	2026-12-02 20:30:41.553
2301	bank:110q8g1g5dap:1:protractor	110q8g1g5dap	Protractor	protractor	BANK	1	15	scraper	2026-12-02 20:30:41.553
2302	bank:110q8g1g5dap:1:measuring cup	110q8g1g5dap	Measuring Cup	measuring cup	BANK	1	15	scraper	2026-12-02 20:30:41.553
2303	bank:110q8g1g5dap:1:measuring spoon	110q8g1g5dap	Measuring Spoon	measuring spoon	BANK	1	15	scraper	2026-12-02 20:30:41.553
2304	bank:110q8g1g5dap:1:speedometer	110q8g1g5dap	Speedometer	speedometer	BANK	1	15	scraper	2026-12-02 20:30:41.553
2305	bank:110q8g1g5dap:1:odometer	110q8g1g5dap	Odometer	odometer	BANK	1	15	scraper	2026-12-02 20:30:41.553
2306	bank:110q8g1g5dap:1:altimeter	110q8g1g5dap	Altimeter	altimeter	BANK	1	15	scraper	2026-12-02 20:30:41.553
2307	bank:110q8g1g5dap:1:pressure gauge	110q8g1g5dap	Pressure Gauge	pressure gauge	BANK	1	15	scraper	2026-12-02 20:30:41.553
2308	bank:110q8g1g5dap:1:multimeter	110q8g1g5dap	Multimeter	multimeter	BANK	1	15	scraper	2026-12-02 20:30:41.553
2309	bank:110q8g1g5dap:2:vernier caliper	110q8g1g5dap	Vernier Caliper	vernier caliper	BANK	2	30	scraper	2026-12-02 20:30:41.553
2310	bank:110q8g1g5dap:2:tape rule	110q8g1g5dap	Tape Rule	tape rule	BANK	2	30	scraper	2026-12-02 20:30:41.553
2311	bank:110q8g1g5dap:2:kitchen scale	110q8g1g5dap	Kitchen Scale	kitchen scale	BANK	2	30	scraper	2026-12-02 20:30:41.553
2312	bank:110q8g1g5dap:2:bathroom scale	110q8g1g5dap	Bathroom Scale	bathroom scale	BANK	2	30	scraper	2026-12-02 20:30:41.553
2313	bank:110q8g1g5dap:2:food scale	110q8g1g5dap	Food Scale	food scale	BANK	2	30	scraper	2026-12-02 20:30:41.553
2314	bank:110q8g1g5dap:2:laser measure	110q8g1g5dap	Laser Measure	laser measure	BANK	2	30	scraper	2026-12-02 20:30:41.553
2315	bank:110q8g1g5dap:2:timing light	110q8g1g5dap	Timing Light	timing light	BANK	2	30	scraper	2026-12-02 20:30:41.553
2316	bank:110q8g1g5dap:2:goniometer	110q8g1g5dap	Goniometer	goniometer	BANK	2	30	scraper	2026-12-02 20:30:41.553
2317	bank:110q8g1g5dap:2:hydrometer	110q8g1g5dap	Hydrometer	hydrometer	BANK	2	30	scraper	2026-12-02 20:30:41.553
2318	bank:110q8g1g5dap:2:barometer	110q8g1g5dap	Barometer	barometer	BANK	2	30	scraper	2026-12-02 20:30:41.553
2319	bank:110q8g1g5dap:3:planimeter	110q8g1g5dap	Planimeter	planimeter	BANK	3	60	scraper	2026-12-02 20:30:41.553
2320	bank:110q8g1g5dap:3:transit level	110q8g1g5dap	Transit Level	transit level	BANK	3	60	scraper	2026-12-02 20:30:41.553
2321	bank:110q8g1g5dap:3:total station	110q8g1g5dap	Total Station	total station	BANK	3	60	scraper	2026-12-02 20:30:41.553
2322	bank:110q8g1g5dap:3:surveyors wheel	110q8g1g5dap	Surveyor's Wheel	surveyors wheel	BANK	3	60	scraper	2026-12-02 20:30:41.553
2323	bank:110q8g1g5dap:3:chronograph	110q8g1g5dap	Chronograph	chronograph	BANK	3	60	scraper	2026-12-02 20:30:41.553
2324	bank:110q8g1g5dap:3:manometer tube	110q8g1g5dap	Manometer Tube	manometer tube	BANK	3	60	scraper	2026-12-02 20:30:41.553
2325	bank:110q8g1g5dap:3:drafting scale	110q8g1g5dap	Drafting Scale	drafting scale	BANK	3	60	scraper	2026-12-02 20:30:41.553
2326	bank:110q8g1g5dap:3:film gauge	110q8g1g5dap	Film Gauge	film gauge	BANK	3	60	scraper	2026-12-02 20:30:41.553
2327	bank:110q8g1g5dap:3:feeler gauge	110q8g1g5dap	Feeler Gauge	feeler gauge	BANK	3	60	scraper	2026-12-02 20:30:41.553
2328	bank:110q8g1g5dap:3:ring gauge	110q8g1g5dap	Ring Gauge	ring gauge	BANK	3	60	scraper	2026-12-02 20:30:41.553
2329	bank:110q8g1g5dap:4:traveling microscope	110q8g1g5dap	Traveling Microscope	traveling microscope	BANK	4	85	scraper	2026-12-02 20:30:41.553
2330	bank:110q8g1g5dap:4:optical comparator	110q8g1g5dap	Optical Comparator	optical comparator	BANK	4	85	scraper	2026-12-02 20:30:41.553
2331	bank:110q8g1g5dap:4:height gauge	110q8g1g5dap	Height Gauge	height gauge	BANK	4	85	scraper	2026-12-02 20:30:41.553
2332	bank:110q8g1g5dap:4:surface plate	110q8g1g5dap	Surface Plate	surface plate	BANK	4	85	scraper	2026-12-02 20:30:41.553
2333	bank:110q8g1g5dap:4:dial indicator	110q8g1g5dap	Dial Indicator	dial indicator	BANK	4	85	scraper	2026-12-02 20:30:41.553
2334	bank:110q8g1g5dap:4:test indicator	110q8g1g5dap	Test Indicator	test indicator	BANK	4	85	scraper	2026-12-02 20:30:41.553
2335	bank:110q8g1g5dap:4:sine bar	110q8g1g5dap	Sine Bar	sine bar	BANK	4	85	scraper	2026-12-02 20:30:41.553
2336	bank:110q8g1g5dap:4:angle gauge	110q8g1g5dap	Angle Gauge	angle gauge	BANK	4	85	scraper	2026-12-02 20:30:41.553
2337	bank:110q8g1g5dap:4:radius gauge	110q8g1g5dap	Radius Gauge	radius gauge	BANK	4	85	scraper	2026-12-02 20:30:41.553
2338	bank:110q8g1g5dap:4:thickness gauge	110q8g1g5dap	Thickness Gauge	thickness gauge	BANK	4	85	scraper	2026-12-02 20:30:41.553
2339	bank:110q8g1g5dap:5:aethalometer	110q8g1g5dap	Aethalometer	aethalometer	BANK	5	100	scraper	2026-12-02 20:30:41.553
2340	bank:110q8g1g5dap:5:areometer	110q8g1g5dap	Areometer	areometer	BANK	5	100	scraper	2026-12-02 20:30:41.553
2341	bank:110q8g1g5dap:5:sphygmograph	110q8g1g5dap	Sphygmograph	sphygmograph	BANK	5	100	scraper	2026-12-02 20:30:41.553
2342	bank:110q8g1g5dap:5:plethysmograph	110q8g1g5dap	Plethysmograph	plethysmograph	BANK	5	100	scraper	2026-12-02 20:30:41.553
2343	bank:110q8g1g5dap:5:chronoscope	110q8g1g5dap	Chronoscope	chronoscope	BANK	5	100	scraper	2026-12-02 20:30:41.553
2344	bank:110q8g1g5dap:5:cathetometer	110q8g1g5dap	Cathetometer	cathetometer	BANK	5	100	scraper	2026-12-02 20:30:41.553
2345	bank:110q8g1g5dap:5:hypsometer	110q8g1g5dap	Hypsometer	hypsometer	BANK	5	100	scraper	2026-12-02 20:30:41.553
2346	bank:110q8g1g5dap:5:kymograph	110q8g1g5dap	Kymograph	kymograph	BANK	5	100	scraper	2026-12-02 20:30:41.553
2347	bank:110q8g1g5dap:5:lactometer	110q8g1g5dap	Lactometer	lactometer	BANK	5	100	scraper	2026-12-02 20:30:41.553
2348	bank:110q8g1g5dap:5:eudiometer	110q8g1g5dap	Eudiometer	eudiometer	BANK	5	100	scraper	2026-12-02 20:30:41.553
2349	bank:b08b01996e36:0:boom	b08b01996e36	Boom	boom	BANK	0	10	scraper	2026-12-02 20:30:42.474
2350	bank:b08b01996e36:0:crash	b08b01996e36	Crash	crash	BANK	0	10	scraper	2026-12-02 20:30:42.474
2351	bank:b08b01996e36:0:pop	b08b01996e36	Pop	pop	BANK	0	10	scraper	2026-12-02 20:30:42.474
2352	bank:b08b01996e36:0:bang	b08b01996e36	Bang	bang	BANK	0	10	scraper	2026-12-02 20:30:42.474
2353	bank:b08b01996e36:0:splash	b08b01996e36	Splash	splash	BANK	0	10	scraper	2026-12-02 20:30:42.474
2354	bank:b08b01996e36:0:thud	b08b01996e36	Thud	thud	BANK	0	10	scraper	2026-12-02 20:30:42.474
2355	bank:b08b01996e36:0:clang	b08b01996e36	Clang	clang	BANK	0	10	scraper	2026-12-02 20:30:42.474
2356	bank:b08b01996e36:0:beep	b08b01996e36	Beep	beep	BANK	0	10	scraper	2026-12-02 20:30:42.474
2357	bank:b08b01996e36:0:ding	b08b01996e36	Ding	ding	BANK	0	10	scraper	2026-12-02 20:30:42.474
2358	bank:b08b01996e36:0:click	b08b01996e36	Click	click	BANK	0	10	scraper	2026-12-02 20:30:42.474
2359	bank:b08b01996e36:1:whoosh	b08b01996e36	Whoosh	whoosh	BANK	1	15	scraper	2026-12-02 20:30:42.474
2360	bank:b08b01996e36:1:zap	b08b01996e36	Zap	zap	BANK	1	15	scraper	2026-12-02 20:30:42.474
2361	bank:b08b01996e36:1:splat	b08b01996e36	Splat	splat	BANK	1	15	scraper	2026-12-02 20:30:42.474
2362	bank:b08b01996e36:1:whistle	b08b01996e36	Whistle	whistle	BANK	1	15	scraper	2026-12-02 20:30:42.474
2363	bank:b08b01996e36:1:buzz	b08b01996e36	Buzz	buzz	BANK	1	15	scraper	2026-12-02 20:30:42.474
2364	bank:b08b01996e36:1:clunk	b08b01996e36	Clunk	clunk	BANK	1	15	scraper	2026-12-02 20:30:42.474
2365	bank:b08b01996e36:1:thunk	b08b01996e36	Thunk	thunk	BANK	1	15	scraper	2026-12-02 20:30:42.474
2366	bank:b08b01996e36:1:boing	b08b01996e36	Boing	boing	BANK	1	15	scraper	2026-12-02 20:30:42.474
2367	bank:b08b01996e36:1:boink	b08b01996e36	Boink	boink	BANK	1	15	scraper	2026-12-02 20:30:42.474
2368	bank:b08b01996e36:1:smack	b08b01996e36	Smack	smack	BANK	1	15	scraper	2026-12-02 20:30:42.474
2369	bank:b08b01996e36:2:clatter	b08b01996e36	Clatter	clatter	BANK	2	30	scraper	2026-12-02 20:30:42.474
2370	bank:b08b01996e36:2:bump	b08b01996e36	Bump	bump	BANK	2	30	scraper	2026-12-02 20:30:42.474
2371	bank:b08b01996e36:2:whiz	b08b01996e36	Whiz	whiz	BANK	2	30	scraper	2026-12-02 20:30:42.474
2372	bank:b08b01996e36:2:whip crack	b08b01996e36	Whip Crack	whip crack	BANK	2	30	scraper	2026-12-02 20:30:42.474
2373	bank:b08b01996e36:2:coin drop	b08b01996e36	Coin Drop	coin drop	BANK	2	30	scraper	2026-12-02 20:30:42.474
2374	bank:b08b01996e36:2:plonk	b08b01996e36	Plonk	plonk	BANK	2	30	scraper	2026-12-02 20:30:42.474
2375	bank:b08b01996e36:2:water slosh	b08b01996e36	Water Slosh	water slosh	BANK	2	30	scraper	2026-12-02 20:30:42.474
2376	bank:b08b01996e36:2:water pour	b08b01996e36	Water Pour	water pour	BANK	2	30	scraper	2026-12-02 20:30:42.474
2377	bank:b08b01996e36:2:water spray	b08b01996e36	Water Spray	water spray	BANK	2	30	scraper	2026-12-02 20:30:42.474
2378	bank:b08b01996e36:2:glug	b08b01996e36	Glug	glug	BANK	2	30	scraper	2026-12-02 20:30:42.474
2379	bank:b08b01996e36:3:plip	b08b01996e36	Plip	plip	BANK	3	60	scraper	2026-12-02 20:30:42.474
2380	bank:b08b01996e36:3:drain gurgle	b08b01996e36	Drain Gurgle	drain gurgle	BANK	3	60	scraper	2026-12-02 20:30:42.474
2381	bank:b08b01996e36:3:pressure cooker whistle	b08b01996e36	Pressure Cooker Whistle	pressure cooker whistle	BANK	3	60	scraper	2026-12-02 20:30:42.474
2382	bank:b08b01996e36:3:carriage return bell	b08b01996e36	Carriage Return Bell	carriage return bell	BANK	3	60	scraper	2026-12-02 20:30:42.474
2383	bank:b08b01996e36:3:propeller whir	b08b01996e36	Propeller Whir	propeller whir	BANK	3	60	scraper	2026-12-02 20:30:42.474
2384	bank:b08b01996e36:3:power surge	b08b01996e36	Power Surge	power surge	BANK	3	60	scraper	2026-12-02 20:30:42.474
2385	bank:b08b01996e36:3:footsteps in water	b08b01996e36	Footsteps in Water	footsteps in water	BANK	3	60	scraper	2026-12-02 20:30:42.474
2386	bank:b08b01996e36:3:geiger counter clicking	b08b01996e36	Geiger Counter Clicking	geiger counter clicking	BANK	3	60	scraper	2026-12-02 20:30:42.474
2387	bank:b08b01996e36:3:owl wings flapping	b08b01996e36	Owl Wings Flapping	owl wings flapping	BANK	3	60	scraper	2026-12-02 20:30:42.474
2388	bank:b08b01996e36:3:cassette tape eject	b08b01996e36	Cassette Tape Eject	cassette tape eject	BANK	3	60	scraper	2026-12-02 20:30:42.474
2389	bank:b08b01996e36:5:cymbal choke	b08b01996e36	Cymbal Choke	cymbal choke	BANK	5	100	scraper	2026-12-02 20:30:42.474
2390	bank:b08b01996e36:5:radio squelch	b08b01996e36	Radio Squelch	radio squelch	BANK	5	100	scraper	2026-12-02 20:30:42.474
2391	bank:b08b01996e36:5:seismic charge	b08b01996e36	Seismic Charge	seismic charge	BANK	5	100	scraper	2026-12-02 20:30:42.474
2392	bank:b08b01996e36:5:sosumi alert	b08b01996e36	Sosumi Alert	sosumi alert	BANK	5	100	scraper	2026-12-02 20:30:42.474
2393	bank:b08b01996e36:5:rotary phone dial return	b08b01996e36	Rotary Phone Dial Return	rotary phone dial return	BANK	5	100	scraper	2026-12-02 20:30:42.474
2394	bank:1154wxg1sd87:0:skiing	1154wxg1sd87	Skiing	skiing	BANK	0	10	scraper	2026-12-02 20:30:43.484
2395	bank:1154wxg1sd87:0:snowboarding	1154wxg1sd87	Snowboarding	snowboarding	BANK	0	10	scraper	2026-12-02 20:30:43.484
2396	bank:1154wxg1sd87:0:snowshoeing	1154wxg1sd87	Snowshoeing	snowshoeing	BANK	0	10	scraper	2026-12-02 20:30:43.484
2397	bank:1154wxg1sd87:0:sledding	1154wxg1sd87	Sledding	sledding	BANK	0	10	scraper	2026-12-02 20:30:43.484
2398	bank:1154wxg1sd87:0:tobogganing	1154wxg1sd87	Tobogganing	tobogganing	BANK	0	10	scraper	2026-12-02 20:30:43.484
2399	bank:1154wxg1sd87:1:cross country skiing	1154wxg1sd87	Cross-Country Skiing	cross country skiing	BANK	1	15	scraper	2026-12-02 20:30:43.484
2400	bank:1154wxg1sd87:1:alpine skiing	1154wxg1sd87	Alpine Skiing	alpine skiing	BANK	1	15	scraper	2026-12-02 20:30:43.484
2401	bank:1154wxg1sd87:1:downhill skiing	1154wxg1sd87	Downhill Skiing	downhill skiing	BANK	1	15	scraper	2026-12-02 20:30:43.484
2402	bank:1154wxg1sd87:1:biathlon	1154wxg1sd87	Biathlon	biathlon	BANK	1	15	scraper	2026-12-02 20:30:43.484
2403	bank:1154wxg1sd87:1:ski jumping	1154wxg1sd87	Ski Jumping	ski jumping	BANK	1	15	scraper	2026-12-02 20:30:43.484
2404	bank:1154wxg1sd87:1:freestyle skiing	1154wxg1sd87	Freestyle Skiing	freestyle skiing	BANK	1	15	scraper	2026-12-02 20:30:43.484
2405	bank:1154wxg1sd87:1:snowmobile racing	1154wxg1sd87	Snowmobile Racing	snowmobile racing	BANK	1	15	scraper	2026-12-02 20:30:43.484
2406	bank:1154wxg1sd87:1:dog sled racing	1154wxg1sd87	Dog Sled Racing	dog sled racing	BANK	1	15	scraper	2026-12-02 20:30:43.484
2407	bank:1154wxg1sd87:1:telemark skiing	1154wxg1sd87	Telemark Skiing	telemark skiing	BANK	1	15	scraper	2026-12-02 20:30:43.484
2408	bank:1154wxg1sd87:1:nordic combined	1154wxg1sd87	Nordic Combined	nordic combined	BANK	1	15	scraper	2026-12-02 20:30:43.484
2409	bank:1154wxg1sd87:2:slalom skiing	1154wxg1sd87	Slalom Skiing	slalom skiing	BANK	2	30	scraper	2026-12-02 20:30:43.484
2410	bank:1154wxg1sd87:2:giant slalom	1154wxg1sd87	Giant Slalom	giant slalom	BANK	2	30	scraper	2026-12-02 20:30:43.484
2411	bank:1154wxg1sd87:2:super g	1154wxg1sd87	Super-G	super g	BANK	2	30	scraper	2026-12-02 20:30:43.484
2412	bank:1154wxg1sd87:2:backcountry skiing	1154wxg1sd87	Backcountry Skiing	backcountry skiing	BANK	2	30	scraper	2026-12-02 20:30:43.484
2413	bank:1154wxg1sd87:2:mogul skiing	1154wxg1sd87	Mogul Skiing	mogul skiing	BANK	2	30	scraper	2026-12-02 20:30:43.484
2414	bank:1154wxg1sd87:2:ski touring	1154wxg1sd87	Ski Touring	ski touring	BANK	2	30	scraper	2026-12-02 20:30:43.484
2415	bank:1154wxg1sd87:2:ski mountaineering	1154wxg1sd87	Ski Mountaineering	ski mountaineering	BANK	2	30	scraper	2026-12-02 20:30:43.484
2416	bank:1154wxg1sd87:2:snowkiting	1154wxg1sd87	Snowkiting	snowkiting	BANK	2	30	scraper	2026-12-02 20:30:43.484
2417	bank:1154wxg1sd87:2:ski cross	1154wxg1sd87	Ski Cross	ski cross	BANK	2	30	scraper	2026-12-02 20:30:43.484
2418	bank:1154wxg1sd87:2:snowboard cross	1154wxg1sd87	Snowboard Cross	snowboard cross	BANK	2	30	scraper	2026-12-02 20:30:43.484
2419	bank:1154wxg1sd87:3:snow golf	1154wxg1sd87	Snow Golf	snow golf	BANK	3	60	scraper	2026-12-02 20:30:43.484
2420	bank:1154wxg1sd87:3:winter triathlon	1154wxg1sd87	Winter Triathlon	winter triathlon	BANK	3	60	scraper	2026-12-02 20:30:43.484
2421	bank:1154wxg1sd87:3:snow kayaking	1154wxg1sd87	Snow Kayaking	snow kayaking	BANK	3	60	scraper	2026-12-02 20:30:43.484
2422	bank:1154wxg1sd87:3:ski ballet	1154wxg1sd87	Ski Ballet	ski ballet	BANK	3	60	scraper	2026-12-02 20:30:43.484
2423	bank:1154wxg1sd87:3:speed riding	1154wxg1sd87	Speed Riding	speed riding	BANK	3	60	scraper	2026-12-02 20:30:43.484
2424	bank:1154wxg1sd87:3:luge	1154wxg1sd87	Luge	luge	BANK	3	60	scraper	2026-12-02 20:30:43.484
2425	bank:1154wxg1sd87:3:skeleton	1154wxg1sd87	Skeleton	skeleton	BANK	3	60	scraper	2026-12-02 20:30:43.484
2426	bank:1154wxg1sd87:3:bobsleigh	1154wxg1sd87	Bobsleigh	bobsleigh	BANK	3	60	scraper	2026-12-02 20:30:43.484
2427	bank:1154wxg1sd87:3:snow sled racing	1154wxg1sd87	Snow Sled Racing	snow sled racing	BANK	3	60	scraper	2026-12-02 20:30:43.484
2428	bank:1154wxg1sd87:3:snowboarding slopestyle	1154wxg1sd87	Snowboarding Slopestyle	snowboarding slopestyle	BANK	3	60	scraper	2026-12-02 20:30:43.484
2429	bank:1154wxg1sd87:4:military patrol	1154wxg1sd87	Military Patrol	military patrol	BANK	4	85	scraper	2026-12-02 20:30:43.484
2430	bank:1154wxg1sd87:4:fat bike racing	1154wxg1sd87	Fat Bike Racing	fat bike racing	BANK	4	85	scraper	2026-12-02 20:30:43.484
2431	bank:1154wxg1sd87:4:winter beach volleyball	1154wxg1sd87	Winter Beach Volleyball	winter beach volleyball	BANK	4	85	scraper	2026-12-02 20:30:43.484
2432	bank:1154wxg1sd87:4:snowshoe racing	1154wxg1sd87	Snowshoe Racing	snowshoe racing	BANK	4	85	scraper	2026-12-02 20:30:43.484
2433	bank:1154wxg1sd87:4:downhill mountain biking on snow	1154wxg1sd87	Downhill Mountain Biking On Snow	downhill mountain biking on snow	BANK	4	85	scraper	2026-12-02 20:30:43.484
2434	bank:1154wxg1sd87:4:snow handball	1154wxg1sd87	Snow Handball	snow handball	BANK	4	85	scraper	2026-12-02 20:30:43.484
2435	bank:1154wxg1sd87:4:snow cricket	1154wxg1sd87	Snow Cricket	snow cricket	BANK	4	85	scraper	2026-12-02 20:30:43.484
2436	bank:1154wxg1sd87:4:snow tennis	1154wxg1sd87	Snow Tennis	snow tennis	BANK	4	85	scraper	2026-12-02 20:30:43.484
2437	bank:1154wxg1sd87:4:snow badminton	1154wxg1sd87	Snow Badminton	snow badminton	BANK	4	85	scraper	2026-12-02 20:30:43.484
2438	bank:1154wxg1sd87:4:snow baseball	1154wxg1sd87	Snow Baseball	snow baseball	BANK	4	85	scraper	2026-12-02 20:30:43.484
2439	bank:1154wxg1sd87:5:winter pentathlon	1154wxg1sd87	Winter Pentathlon	winter pentathlon	BANK	5	100	scraper	2026-12-02 20:30:43.484
2440	bank:1154wxg1sd87:5:ski archery	1154wxg1sd87	Ski Archery	ski archery	BANK	5	100	scraper	2026-12-02 20:30:43.484
2441	bank:11b9maeazi1i:0:poker	11b9maeazi1i	Poker	poker	BANK	0	10	scraper	2026-12-02 20:31:51.936
2442	bank:11b9maeazi1i:0:solitaire	11b9maeazi1i	Solitaire	solitaire	BANK	0	10	scraper	2026-12-02 20:31:51.936
2443	bank:11b9maeazi1i:0:blackjack	11b9maeazi1i	Blackjack	blackjack	BANK	0	10	scraper	2026-12-02 20:31:51.936
2444	bank:11b9maeazi1i:0:rummy	11b9maeazi1i	Rummy	rummy	BANK	0	10	scraper	2026-12-02 20:31:51.936
2445	bank:11b9maeazi1i:0:bridge	11b9maeazi1i	Bridge	bridge	BANK	0	10	scraper	2026-12-02 20:31:51.936
2446	bank:11b9maeazi1i:1:hearts	11b9maeazi1i	Hearts	hearts	BANK	1	15	scraper	2026-12-02 20:31:51.936
2447	bank:11b9maeazi1i:1:spades	11b9maeazi1i	Spades	spades	BANK	1	15	scraper	2026-12-02 20:31:51.936
2448	bank:11b9maeazi1i:1:go fish	11b9maeazi1i	Go Fish	go fish	BANK	1	15	scraper	2026-12-02 20:31:51.936
2449	bank:11b9maeazi1i:1:war	11b9maeazi1i	War	war	BANK	1	15	scraper	2026-12-02 20:31:51.936
2450	bank:11b9maeazi1i:1:crazy eights	11b9maeazi1i	Crazy Eights	crazy eights	BANK	1	15	scraper	2026-12-02 20:31:51.936
2451	bank:11b9maeazi1i:1:euchre	11b9maeazi1i	Euchre	euchre	BANK	1	15	scraper	2026-12-02 20:31:51.936
2452	bank:11b9maeazi1i:1:canasta	11b9maeazi1i	Canasta	canasta	BANK	1	15	scraper	2026-12-02 20:31:51.936
2453	bank:11b9maeazi1i:1:gin rummy	11b9maeazi1i	Gin Rummy	gin rummy	BANK	1	15	scraper	2026-12-02 20:31:51.936
2454	bank:11b9maeazi1i:1:pinochle	11b9maeazi1i	Pinochle	pinochle	BANK	1	15	scraper	2026-12-02 20:31:51.936
2455	bank:11b9maeazi1i:1:cribbage	11b9maeazi1i	Cribbage	cribbage	BANK	1	15	scraper	2026-12-02 20:31:51.936
2456	bank:11b9maeazi1i:2:whist	11b9maeazi1i	Whist	whist	BANK	2	30	scraper	2026-12-02 20:31:51.936
2457	bank:11b9maeazi1i:2:klondike	11b9maeazi1i	Klondike	klondike	BANK	2	30	scraper	2026-12-02 20:31:51.936
2458	bank:11b9maeazi1i:2:spider solitaire	11b9maeazi1i	Spider Solitaire	spider solitaire	BANK	2	30	scraper	2026-12-02 20:31:51.936
2459	bank:11b9maeazi1i:2:freecell	11b9maeazi1i	FreeCell	freecell	BANK	2	30	scraper	2026-12-02 20:31:51.936
2460	bank:11b9maeazi1i:2:scopa	11b9maeazi1i	Scopa	scopa	BANK	2	30	scraper	2026-12-02 20:31:51.936
2461	bank:11b9maeazi1i:2:baccarat	11b9maeazi1i	Baccarat	baccarat	BANK	2	30	scraper	2026-12-02 20:31:51.936
2462	bank:11b9maeazi1i:2:uno	11b9maeazi1i	Uno	uno	BANK	2	30	scraper	2026-12-02 20:31:51.936
2463	bank:11b9maeazi1i:2:old maid	11b9maeazi1i	Old Maid	old maid	BANK	2	30	scraper	2026-12-02 20:31:51.936
2464	bank:11b9maeazi1i:2:kemps	11b9maeazi1i	Kemps	kemps	BANK	2	30	scraper	2026-12-02 20:31:51.936
2465	bank:11b9maeazi1i:2:mao	11b9maeazi1i	Mao	mao	BANK	2	30	scraper	2026-12-02 20:31:51.936
2466	bank:11b9maeazi1i:3:sevens	11b9maeazi1i	Sevens	sevens	BANK	3	60	scraper	2026-12-02 20:31:51.936
2467	bank:11b9maeazi1i:3:thirty one	11b9maeazi1i	Thirty-One	thirty one	BANK	3	60	scraper	2026-12-02 20:31:51.936
2468	bank:11b9maeazi1i:3:nertz	11b9maeazi1i	Nertz	nertz	BANK	3	60	scraper	2026-12-02 20:31:51.936
2469	bank:11b9maeazi1i:3:pyramid	11b9maeazi1i	Pyramid	pyramid	BANK	3	60	scraper	2026-12-02 20:31:51.936
2470	bank:11b9maeazi1i:3:yukon	11b9maeazi1i	Yukon	yukon	BANK	3	60	scraper	2026-12-02 20:31:51.936
2471	bank:11b9maeazi1i:3:scat	11b9maeazi1i	Scat	scat	BANK	3	60	scraper	2026-12-02 20:31:51.936
2472	bank:11b9maeazi1i:3:shanghai rummy	11b9maeazi1i	Shanghai Rummy	shanghai rummy	BANK	3	60	scraper	2026-12-02 20:31:51.936
2473	bank:11b9maeazi1i:3:hand and foot	11b9maeazi1i	Hand and Foot	hand and foot	BANK	3	60	scraper	2026-12-02 20:31:51.936
2474	bank:11b9maeazi1i:3:meld	11b9maeazi1i	Meld	meld	BANK	3	60	scraper	2026-12-02 20:31:51.936
2475	bank:11b9maeazi1i:3:knock rummy	11b9maeazi1i	Knock Rummy	knock rummy	BANK	3	60	scraper	2026-12-02 20:31:51.936
2476	bank:11b9maeazi1i:4:schwarzer peter	11b9maeazi1i	Schwarzer Peter	schwarzer peter	BANK	4	85	scraper	2026-12-02 20:31:51.936
2477	bank:11b9maeazi1i:4:borax	11b9maeazi1i	Borax	borax	BANK	4	85	scraper	2026-12-02 20:31:51.936
2478	bank:11b9maeazi1i:4:bomba	11b9maeazi1i	Bomba	bomba	BANK	4	85	scraper	2026-12-02 20:31:51.936
2479	bank:11b9maeazi1i:4:brisca	11b9maeazi1i	Brisca	brisca	BANK	4	85	scraper	2026-12-02 20:31:51.936
2480	bank:11b9maeazi1i:4:bura	11b9maeazi1i	Bura	bura	BANK	4	85	scraper	2026-12-02 20:31:51.936
2481	bank:11b9maeazi1i:4:bazar	11b9maeazi1i	Bazar	bazar	BANK	4	85	scraper	2026-12-02 20:31:51.936
2482	bank:11b9maeazi1i:4:basset	11b9maeazi1i	Basset	basset	BANK	4	85	scraper	2026-12-02 20:31:51.936
2483	bank:11b9maeazi1i:4:bela	11b9maeazi1i	Bela	bela	BANK	4	85	scraper	2026-12-02 20:31:51.936
2484	bank:11b9maeazi1i:4:bebop	11b9maeazi1i	Bebop	bebop	BANK	4	85	scraper	2026-12-02 20:31:51.936
2485	bank:11b9maeazi1i:4:berg	11b9maeazi1i	Berg	berg	BANK	4	85	scraper	2026-12-02 20:31:51.936
2486	bank:11b9maeazi1i:5:kabu	11b9maeazi1i	Kabu	kabu	BANK	5	100	scraper	2026-12-02 20:31:51.936
2487	bank:11b9maeazi1i:5:lanterloo	11b9maeazi1i	Lanterloo	lanterloo	BANK	5	100	scraper	2026-12-02 20:31:51.936
2488	bank:11b9maeazi1i:5:lora	11b9maeazi1i	Lora	lora	BANK	5	100	scraper	2026-12-02 20:31:51.936
2489	bank:11b9maeazi1i:5:moulin	11b9maeazi1i	Moulin	moulin	BANK	5	100	scraper	2026-12-02 20:31:51.936
2490	bank:11b9maeazi1i:5:nosey	11b9maeazi1i	Nosey	nosey	BANK	5	100	scraper	2026-12-02 20:31:51.936
2491	bank:11b9maeazi1i:5:paskahousu	11b9maeazi1i	Paskahousu	paskahousu	BANK	5	100	scraper	2026-12-02 20:31:51.936
2492	bank:11b9maeazi1i:5:tablanette	11b9maeazi1i	Tablanette	tablanette	BANK	5	100	scraper	2026-12-02 20:31:51.936
2493	bank:11b9maeazi1i:5:vira	11b9maeazi1i	Vira	vira	BANK	5	100	scraper	2026-12-02 20:31:51.936
2494	bank:11b9maeazi1i:5:whiskey poker	11b9maeazi1i	Whiskey Poker	whiskey poker	BANK	5	100	scraper	2026-12-02 20:31:51.936
2495	bank:11b9maeazi1i:5:zole	11b9maeazi1i	Zole	zole	BANK	5	100	scraper	2026-12-02 20:31:51.936
2496	bank:20ffce71vrnr:0:american	20ffce71vrnr	American	american	BANK	0	10	scraper	2026-12-02 20:31:52.692
2497	bank:20ffce71vrnr:0:british	20ffce71vrnr	British	british	BANK	0	10	scraper	2026-12-02 20:31:52.692
2498	bank:20ffce71vrnr:0:french	20ffce71vrnr	French	french	BANK	0	10	scraper	2026-12-02 20:31:52.692
2499	bank:20ffce71vrnr:0:german	20ffce71vrnr	German	german	BANK	0	10	scraper	2026-12-02 20:31:52.692
2500	bank:20ffce71vrnr:0:italian	20ffce71vrnr	Italian	italian	BANK	0	10	scraper	2026-12-02 20:31:52.692
2501	bank:20ffce71vrnr:0:spanish	20ffce71vrnr	Spanish	spanish	BANK	0	10	scraper	2026-12-02 20:31:52.692
2502	bank:20ffce71vrnr:0:chinese	20ffce71vrnr	Chinese	chinese	BANK	0	10	scraper	2026-12-02 20:31:52.692
2503	bank:20ffce71vrnr:0:japanese	20ffce71vrnr	Japanese	japanese	BANK	0	10	scraper	2026-12-02 20:31:52.692
2504	bank:20ffce71vrnr:0:mexican	20ffce71vrnr	Mexican	mexican	BANK	0	10	scraper	2026-12-02 20:31:52.692
2505	bank:20ffce71vrnr:0:canadian	20ffce71vrnr	Canadian	canadian	BANK	0	10	scraper	2026-12-02 20:31:52.692
2506	bank:20ffce71vrnr:1:irish	20ffce71vrnr	Irish	irish	BANK	1	15	scraper	2026-12-02 20:31:52.692
2507	bank:20ffce71vrnr:1:australian	20ffce71vrnr	Australian	australian	BANK	1	15	scraper	2026-12-02 20:31:52.692
2508	bank:20ffce71vrnr:1:english	20ffce71vrnr	English	english	BANK	1	15	scraper	2026-12-02 20:31:52.692
2509	bank:20ffce71vrnr:1:scottish	20ffce71vrnr	Scottish	scottish	BANK	1	15	scraper	2026-12-02 20:31:52.692
2510	bank:20ffce71vrnr:1:russian	20ffce71vrnr	Russian	russian	BANK	1	15	scraper	2026-12-02 20:31:52.692
2511	bank:20ffce71vrnr:1:indian	20ffce71vrnr	Indian	indian	BANK	1	15	scraper	2026-12-02 20:31:52.692
2512	bank:20ffce71vrnr:1:brazilian	20ffce71vrnr	Brazilian	brazilian	BANK	1	15	scraper	2026-12-02 20:31:52.692
2513	bank:20ffce71vrnr:1:greek	20ffce71vrnr	Greek	greek	BANK	1	15	scraper	2026-12-02 20:31:52.692
2514	bank:20ffce71vrnr:1:dutch	20ffce71vrnr	Dutch	dutch	BANK	1	15	scraper	2026-12-02 20:31:52.692
2515	bank:20ffce71vrnr:1:swedish	20ffce71vrnr	Swedish	swedish	BANK	1	15	scraper	2026-12-02 20:31:52.692
2516	bank:20ffce71vrnr:2:norwegian	20ffce71vrnr	Norwegian	norwegian	BANK	2	30	scraper	2026-12-02 20:31:52.692
2517	bank:20ffce71vrnr:2:danish	20ffce71vrnr	Danish	danish	BANK	2	30	scraper	2026-12-02 20:31:52.692
2518	bank:20ffce71vrnr:2:finnish	20ffce71vrnr	Finnish	finnish	BANK	2	30	scraper	2026-12-02 20:31:52.692
2519	bank:20ffce71vrnr:2:belgian	20ffce71vrnr	Belgian	belgian	BANK	2	30	scraper	2026-12-02 20:31:52.692
2520	bank:20ffce71vrnr:2:austrian	20ffce71vrnr	Austrian	austrian	BANK	2	30	scraper	2026-12-02 20:31:52.692
2521	bank:20ffce71vrnr:2:turkish	20ffce71vrnr	Turkish	turkish	BANK	2	30	scraper	2026-12-02 20:31:52.692
2522	bank:20ffce71vrnr:2:egyptian	20ffce71vrnr	Egyptian	egyptian	BANK	2	30	scraper	2026-12-02 20:31:52.692
2523	bank:20ffce71vrnr:2:argentine	20ffce71vrnr	Argentine	argentine	BANK	2	30	scraper	2026-12-02 20:31:52.692
2524	bank:20ffce71vrnr:2:colombian	20ffce71vrnr	Colombian	colombian	BANK	2	30	scraper	2026-12-02 20:31:52.692
2525	bank:20ffce71vrnr:2:cuban	20ffce71vrnr	Cuban	cuban	BANK	2	30	scraper	2026-12-02 20:31:52.692
2526	bank:20ffce71vrnr:3:slovak	20ffce71vrnr	Slovak	slovak	BANK	3	60	scraper	2026-12-02 20:31:52.692
2527	bank:20ffce71vrnr:3:slovenian	20ffce71vrnr	Slovenian	slovenian	BANK	3	60	scraper	2026-12-02 20:31:52.692
2528	bank:20ffce71vrnr:3:lithuanian	20ffce71vrnr	Lithuanian	lithuanian	BANK	3	60	scraper	2026-12-02 20:31:52.692
2529	bank:20ffce71vrnr:3:latvian	20ffce71vrnr	Latvian	latvian	BANK	3	60	scraper	2026-12-02 20:31:52.692
2530	bank:20ffce71vrnr:3:estonian	20ffce71vrnr	Estonian	estonian	BANK	3	60	scraper	2026-12-02 20:31:52.692
2531	bank:20ffce71vrnr:3:albanian	20ffce71vrnr	Albanian	albanian	BANK	3	60	scraper	2026-12-02 20:31:52.692
2532	bank:20ffce71vrnr:3:bosnian	20ffce71vrnr	Bosnian	bosnian	BANK	3	60	scraper	2026-12-02 20:31:52.692
2533	bank:20ffce71vrnr:3:belarusian	20ffce71vrnr	Belarusian	belarusian	BANK	3	60	scraper	2026-12-02 20:31:52.692
2534	bank:20ffce71vrnr:3:georgian	20ffce71vrnr	Georgian	georgian	BANK	3	60	scraper	2026-12-02 20:31:52.692
2535	bank:20ffce71vrnr:3:armenian	20ffce71vrnr	Armenian	armenian	BANK	3	60	scraper	2026-12-02 20:31:52.692
2536	bank:20ffce71vrnr:4:paraguayan	20ffce71vrnr	Paraguayan	paraguayan	BANK	4	85	scraper	2026-12-02 20:31:52.692
2537	bank:20ffce71vrnr:4:honduran	20ffce71vrnr	Honduran	honduran	BANK	4	85	scraper	2026-12-02 20:31:52.692
2538	bank:20ffce71vrnr:4:salvadoran	20ffce71vrnr	Salvadoran	salvadoran	BANK	4	85	scraper	2026-12-02 20:31:52.692
2539	bank:20ffce71vrnr:4:nicaraguan	20ffce71vrnr	Nicaraguan	nicaraguan	BANK	4	85	scraper	2026-12-02 20:31:52.692
2540	bank:20ffce71vrnr:4:burmese	20ffce71vrnr	Burmese	burmese	BANK	4	85	scraper	2026-12-02 20:31:52.692
2541	bank:20ffce71vrnr:4:kazakh	20ffce71vrnr	Kazakh	kazakh	BANK	4	85	scraper	2026-12-02 20:31:52.692
2542	bank:20ffce71vrnr:4:uzbek	20ffce71vrnr	Uzbek	uzbek	BANK	4	85	scraper	2026-12-02 20:31:52.692
2543	bank:20ffce71vrnr:4:emirati	20ffce71vrnr	Emirati	emirati	BANK	4	85	scraper	2026-12-02 20:31:52.692
2544	bank:20ffce71vrnr:4:qatari	20ffce71vrnr	Qatari	qatari	BANK	4	85	scraper	2026-12-02 20:31:52.692
2545	bank:20ffce71vrnr:4:kuwaiti	20ffce71vrnr	Kuwaiti	kuwaiti	BANK	4	85	scraper	2026-12-02 20:31:52.692
2546	bank:20ffce71vrnr:5:omani	20ffce71vrnr	Omani	omani	BANK	5	100	scraper	2026-12-02 20:31:52.692
2547	bank:20ffce71vrnr:5:sammarinese	20ffce71vrnr	Sammarinese	sammarinese	BANK	5	100	scraper	2026-12-02 20:31:52.692
2548	bank:20ffce71vrnr:5:ni vanuatu	20ffce71vrnr	Ni-Vanuatu	ni vanuatu	BANK	5	100	scraper	2026-12-02 20:31:52.692
2549	bank:20ffce71vrnr:5:kittitian	20ffce71vrnr	Kittitian	kittitian	BANK	5	100	scraper	2026-12-02 20:31:52.692
2550	bank:20ffce71vrnr:5:basotho	20ffce71vrnr	Basotho	basotho	BANK	5	100	scraper	2026-12-02 20:31:52.692
2551	bank:20ffce71vrnr:5:burkinabe	20ffce71vrnr	Burkinabe	burkinabe	BANK	5	100	scraper	2026-12-02 20:31:52.692
2552	bank:20ffce71vrnr:5:malagasy	20ffce71vrnr	Malagasy	malagasy	BANK	5	100	scraper	2026-12-02 20:31:52.692
2553	bank:20ffce71vrnr:5:vincentian	20ffce71vrnr	Vincentian	vincentian	BANK	5	100	scraper	2026-12-02 20:31:52.692
2554	bank:20ffce71vrnr:5:emaswati	20ffce71vrnr	Emaswati	emaswati	BANK	5	100	scraper	2026-12-02 20:31:52.692
2555	bank:20ffce71vrnr:5:beninese	20ffce71vrnr	Beninese	beninese	BANK	5	100	scraper	2026-12-02 20:31:52.692
2556	bank:iv6dd1bh9gay:0:snake	iv6dd1bh9gay	Snake	snake	BANK	0	10	scraper	2026-12-02 20:31:53.737
2557	bank:iv6dd1bh9gay:0:spider	iv6dd1bh9gay	Spider	spider	BANK	0	10	scraper	2026-12-02 20:31:53.737
2558	bank:iv6dd1bh9gay:0:mushroom	iv6dd1bh9gay	Mushroom	mushroom	BANK	0	10	scraper	2026-12-02 20:31:53.737
2559	bank:iv6dd1bh9gay:0:poison ivy	iv6dd1bh9gay	Poison Ivy	poison ivy	BANK	0	10	scraper	2026-12-02 20:31:53.737
2560	bank:iv6dd1bh9gay:0:bleach	iv6dd1bh9gay	Bleach	bleach	BANK	0	10	scraper	2026-12-02 20:31:53.737
2561	bank:iv6dd1bh9gay:0:rat poison	iv6dd1bh9gay	Rat Poison	rat poison	BANK	0	10	scraper	2026-12-02 20:31:53.737
2562	bank:iv6dd1bh9gay:0:arsenic	iv6dd1bh9gay	Arsenic	arsenic	BANK	0	10	scraper	2026-12-02 20:31:53.737
2563	bank:iv6dd1bh9gay:0:poison dart frog	iv6dd1bh9gay	Poison Dart Frog	poison dart frog	BANK	0	10	scraper	2026-12-02 20:31:53.737
2564	bank:iv6dd1bh9gay:0:cyanide	iv6dd1bh9gay	Cyanide	cyanide	BANK	0	10	scraper	2026-12-02 20:31:53.737
2565	bank:iv6dd1bh9gay:1:scorpion	iv6dd1bh9gay	Scorpion	scorpion	BANK	1	15	scraper	2026-12-02 20:31:53.737
2566	bank:iv6dd1bh9gay:1:jellyfish	iv6dd1bh9gay	Jellyfish	jellyfish	BANK	1	15	scraper	2026-12-02 20:31:53.737
2567	bank:iv6dd1bh9gay:1:pufferfish	iv6dd1bh9gay	Pufferfish	pufferfish	BANK	1	15	scraper	2026-12-02 20:31:53.737
2568	bank:iv6dd1bh9gay:1:poison oak	iv6dd1bh9gay	Poison Oak	poison oak	BANK	1	15	scraper	2026-12-02 20:31:53.737
2569	bank:iv6dd1bh9gay:1:hemlock	iv6dd1bh9gay	Hemlock	hemlock	BANK	1	15	scraper	2026-12-02 20:31:53.737
2570	bank:iv6dd1bh9gay:1:lead	iv6dd1bh9gay	Lead	lead	BANK	1	15	scraper	2026-12-02 20:31:53.737
2571	bank:iv6dd1bh9gay:1:mercury	iv6dd1bh9gay	Mercury	mercury	BANK	1	15	scraper	2026-12-02 20:31:53.737
2572	bank:iv6dd1bh9gay:1:antifreeze	iv6dd1bh9gay	Antifreeze	antifreeze	BANK	1	15	scraper	2026-12-02 20:31:53.737
2573	bank:iv6dd1bh9gay:1:carbon monoxide	iv6dd1bh9gay	Carbon Monoxide	carbon monoxide	BANK	1	15	scraper	2026-12-02 20:31:53.737
2574	bank:iv6dd1bh9gay:1:black widow	iv6dd1bh9gay	Black Widow	black widow	BANK	1	15	scraper	2026-12-02 20:31:53.737
2575	bank:iv6dd1bh9gay:2:oleander	iv6dd1bh9gay	Oleander	oleander	BANK	2	30	scraper	2026-12-02 20:31:53.737
2576	bank:iv6dd1bh9gay:2:nightshade	iv6dd1bh9gay	Nightshade	nightshade	BANK	2	30	scraper	2026-12-02 20:31:53.737
2577	bank:iv6dd1bh9gay:2:foxglove	iv6dd1bh9gay	Foxglove	foxglove	BANK	2	30	scraper	2026-12-02 20:31:53.737
2578	bank:iv6dd1bh9gay:2:cigarettes	iv6dd1bh9gay	Cigarettes	cigarettes	BANK	2	30	scraper	2026-12-02 20:31:53.737
2579	bank:iv6dd1bh9gay:2:pesticide	iv6dd1bh9gay	Pesticide	pesticide	BANK	2	30	scraper	2026-12-02 20:31:53.737
2580	bank:iv6dd1bh9gay:2:ammonia	iv6dd1bh9gay	Ammonia	ammonia	BANK	2	30	scraper	2026-12-02 20:31:53.737
2581	bank:iv6dd1bh9gay:2:cleaning products	iv6dd1bh9gay	Cleaning Products	cleaning products	BANK	2	30	scraper	2026-12-02 20:31:53.737
2582	bank:iv6dd1bh9gay:2:chlorine	iv6dd1bh9gay	Chlorine	chlorine	BANK	2	30	scraper	2026-12-02 20:31:53.737
2583	bank:iv6dd1bh9gay:2:gasoline	iv6dd1bh9gay	Gasoline	gasoline	BANK	2	30	scraper	2026-12-02 20:31:53.737
2584	bank:iv6dd1bh9gay:2:chocolate	iv6dd1bh9gay	Chocolate	chocolate	BANK	2	30	scraper	2026-12-02 20:31:53.737
2585	bank:iv6dd1bh9gay:3:death cap	iv6dd1bh9gay	Death Cap	death cap	BANK	3	60	scraper	2026-12-02 20:31:53.737
2586	bank:iv6dd1bh9gay:3:alcohol	iv6dd1bh9gay	Alcohol	alcohol	BANK	3	60	scraper	2026-12-02 20:31:53.737
2587	bank:iv6dd1bh9gay:3:weed killer	iv6dd1bh9gay	Weed Killer	weed killer	BANK	3	60	scraper	2026-12-02 20:31:53.737
2588	bank:iv6dd1bh9gay:3:drain cleaner	iv6dd1bh9gay	Drain Cleaner	drain cleaner	BANK	3	60	scraper	2026-12-02 20:31:53.737
2589	bank:iv6dd1bh9gay:3:laundry pods	iv6dd1bh9gay	Laundry Pods	laundry pods	BANK	3	60	scraper	2026-12-02 20:31:53.737
2590	bank:iv6dd1bh9gay:3:mothballs	iv6dd1bh9gay	Mothballs	mothballs	BANK	3	60	scraper	2026-12-02 20:31:53.737
2591	bank:iv6dd1bh9gay:3:battery acid	iv6dd1bh9gay	Battery Acid	battery acid	BANK	3	60	scraper	2026-12-02 20:31:53.737
2592	bank:iv6dd1bh9gay:3:grapes	iv6dd1bh9gay	Grapes	grapes	BANK	3	60	scraper	2026-12-02 20:31:53.737
2593	bank:iv6dd1bh9gay:3:lilies	iv6dd1bh9gay	Lilies	lilies	BANK	3	60	scraper	2026-12-02 20:31:53.737
2594	bank:iv6dd1bh9gay:3:cherry pits	iv6dd1bh9gay	Cherry Pits	cherry pits	BANK	3	60	scraper	2026-12-02 20:31:53.737
2595	bank:iv6dd1bh9gay:4:giant hogweed	iv6dd1bh9gay	Giant Hogweed	giant hogweed	BANK	4	85	scraper	2026-12-02 20:31:53.737
2596	bank:iv6dd1bh9gay:4:cone snail	iv6dd1bh9gay	Cone Snail	cone snail	BANK	4	85	scraper	2026-12-02 20:31:53.737
2597	bank:iv6dd1bh9gay:4:polonium	iv6dd1bh9gay	Polonium	polonium	BANK	4	85	scraper	2026-12-02 20:31:53.737
2598	bank:iv6dd1bh9gay:4:botulinum toxin	iv6dd1bh9gay	Botulinum Toxin	botulinum toxin	BANK	4	85	scraper	2026-12-02 20:31:53.737
2599	bank:iv6dd1bh9gay:5:manchineel	iv6dd1bh9gay	Manchineel	manchineel	BANK	5	100	scraper	2026-12-02 20:31:53.737
2600	bank:iv6dd1bh9gay:5:destroying angel	iv6dd1bh9gay	Destroying Angel	destroying angel	BANK	5	100	scraper	2026-12-02 20:31:53.737
2601	bank:iv6dd1bh9gay:5:rough skinned newt	iv6dd1bh9gay	Rough-Skinned Newt	rough skinned newt	BANK	5	100	scraper	2026-12-02 20:31:53.737
2602	bank:iv6dd1bh9gay:5:puss caterpillar	iv6dd1bh9gay	Puss Caterpillar	puss caterpillar	BANK	5	100	scraper	2026-12-02 20:31:53.737
2603	bank:iv6dd1bh9gay:5:elderberries	iv6dd1bh9gay	Elderberries	elderberries	BANK	5	100	scraper	2026-12-02 20:31:53.737
2604	bank:iv6dd1bh9gay:5:iocane powder	iv6dd1bh9gay	Iocane Powder	iocane powder	BANK	5	100	scraper	2026-12-02 20:31:53.737
2605	bank:94237df89ccb:0:house	94237df89ccb	House	house	BANK	0	10	scraper	2026-12-02 20:31:54.59
2606	bank:94237df89ccb:0:wall	94237df89ccb	Wall	wall	BANK	0	10	scraper	2026-12-02 20:31:54.59
2607	bank:94237df89ccb:0:chimney	94237df89ccb	Chimney	chimney	BANK	0	10	scraper	2026-12-02 20:31:54.59
2608	bank:94237df89ccb:0:school	94237df89ccb	School	school	BANK	0	10	scraper	2026-12-02 20:31:54.59
2609	bank:94237df89ccb:0:temple	94237df89ccb	Temple	temple	BANK	0	10	scraper	2026-12-02 20:31:54.59
2610	bank:94237df89ccb:0:fort	94237df89ccb	Fort	fort	BANK	0	10	scraper	2026-12-02 20:31:54.59
2611	bank:94237df89ccb:1:fireplace	94237df89ccb	Fireplace	fireplace	BANK	1	15	scraper	2026-12-02 20:31:54.59
2612	bank:94237df89ccb:1:path	94237df89ccb	Path	path	BANK	1	15	scraper	2026-12-02 20:31:54.59
2613	bank:94237df89ccb:1:bridge	94237df89ccb	Bridge	bridge	BANK	1	15	scraper	2026-12-02 20:31:54.59
2614	bank:94237df89ccb:1:cottage	94237df89ccb	Cottage	cottage	BANK	1	15	scraper	2026-12-02 20:31:54.59
2615	bank:94237df89ccb:1:farmhouse	94237df89ccb	Farmhouse	farmhouse	BANK	1	15	scraper	2026-12-02 20:31:54.59
2616	bank:94237df89ccb:1:country house	94237df89ccb	Country House	country house	BANK	1	15	scraper	2026-12-02 20:31:54.59
2617	bank:94237df89ccb:1:apartment building	94237df89ccb	Apartment Building	apartment building	BANK	1	15	scraper	2026-12-02 20:31:54.59
2618	bank:94237df89ccb:1:elementary school	94237df89ccb	Elementary School	elementary school	BANK	1	15	scraper	2026-12-02 20:31:54.59
2619	bank:94237df89ccb:1:library	94237df89ccb	Library	library	BANK	1	15	scraper	2026-12-02 20:31:54.59
2620	bank:94237df89ccb:1:garage	94237df89ccb	Garage	garage	BANK	1	15	scraper	2026-12-02 20:31:54.59
2621	bank:94237df89ccb:2:oven	94237df89ccb	Oven	oven	BANK	2	30	scraper	2026-12-02 20:31:54.59
2622	bank:94237df89ccb:2:garden wall	94237df89ccb	Garden Wall	garden wall	BANK	2	30	scraper	2026-12-02 20:31:54.59
2623	bank:94237df89ccb:2:bungalow	94237df89ccb	Bungalow	bungalow	BANK	2	30	scraper	2026-12-02 20:31:54.59
2624	bank:94237df89ccb:2:townhouse	94237df89ccb	Townhouse	townhouse	BANK	2	30	scraper	2026-12-02 20:31:54.59
2625	bank:94237df89ccb:2:terraced house	94237df89ccb	Terraced House	terraced house	BANK	2	30	scraper	2026-12-02 20:31:54.59
2626	bank:94237df89ccb:2:row house	94237df89ccb	Row House	row house	BANK	2	30	scraper	2026-12-02 20:31:54.59
2627	bank:94237df89ccb:2:semi detached house	94237df89ccb	Semi-Detached House	semi detached house	BANK	2	30	scraper	2026-12-02 20:31:54.59
2628	bank:94237df89ccb:2:condominium building	94237df89ccb	Condominium Building	condominium building	BANK	2	30	scraper	2026-12-02 20:31:54.59
2629	bank:94237df89ccb:2:housing block	94237df89ccb	Housing Block	housing block	BANK	2	30	scraper	2026-12-02 20:31:54.59
2630	bank:94237df89ccb:2:public housing building	94237df89ccb	Public Housing Building	public housing building	BANK	2	30	scraper	2026-12-02 20:31:54.59
2631	bank:94237df89ccb:3:manor house	94237df89ccb	Manor House	manor house	BANK	3	60	scraper	2026-12-02 20:31:54.59
2632	bank:94237df89ccb:3:brownstone	94237df89ccb	Brownstone	brownstone	BANK	3	60	scraper	2026-12-02 20:31:54.59
2633	bank:94237df89ccb:3:textile mill	94237df89ccb	Textile Mill	textile mill	BANK	3	60	scraper	2026-12-02 20:31:54.59
2634	bank:94237df89ccb:3:industrial mill	94237df89ccb	Industrial Mill	industrial mill	BANK	3	60	scraper	2026-12-02 20:31:54.59
2635	bank:94237df89ccb:3:storage building	94237df89ccb	Storage Building	storage building	BANK	3	60	scraper	2026-12-02 20:31:54.59
2636	bank:94237df89ccb:3:winery	94237df89ccb	Winery	winery	BANK	3	60	scraper	2026-12-02 20:31:54.59
2637	bank:94237df89ccb:3:brewery	94237df89ccb	Brewery	brewery	BANK	3	60	scraper	2026-12-02 20:31:54.59
2638	bank:94237df89ccb:3:distillery	94237df89ccb	Distillery	distillery	BANK	3	60	scraper	2026-12-02 20:31:54.59
2639	bank:94237df89ccb:3:storefront	94237df89ccb	Storefront	storefront	BANK	3	60	scraper	2026-12-02 20:31:54.59
2640	bank:94237df89ccb:3:carriage house	94237df89ccb	Carriage House	carriage house	BANK	3	60	scraper	2026-12-02 20:31:54.59
2641	bank:94237df89ccb:4:cider house	94237df89ccb	Cider House	cider house	BANK	4	85	scraper	2026-12-02 20:31:54.59
2642	bank:94237df89ccb:4:boiler firebox	94237df89ccb	Boiler Firebox	boiler firebox	BANK	4	85	scraper	2026-12-02 20:31:54.59
2643	bank:94237df89ccb:4:charcoal pit	94237df89ccb	Charcoal Pit	charcoal pit	BANK	4	85	scraper	2026-12-02 20:31:54.59
2644	bank:94237df89ccb:4:chimney flue	94237df89ccb	Chimney Flue	chimney flue	BANK	4	85	scraper	2026-12-02 20:31:54.59
2645	bank:94237df89ccb:4:perforated screen wall	94237df89ccb	Perforated Screen Wall	perforated screen wall	BANK	4	85	scraper	2026-12-02 20:31:54.59
2646	bank:94237df89ccb:4:planter pedestal	94237df89ccb	Planter Pedestal	planter pedestal	BANK	4	85	scraper	2026-12-02 20:31:54.59
2647	bank:94237df89ccb:4:fountain base	94237df89ccb	Fountain Base	fountain base	BANK	4	85	scraper	2026-12-02 20:31:54.59
2648	bank:94237df89ccb:4:well surround	94237df89ccb	Well Surround	well surround	BANK	4	85	scraper	2026-12-02 20:31:54.59
2649	bank:94237df89ccb:4:inspection chamber	94237df89ccb	Inspection Chamber	inspection chamber	BANK	4	85	scraper	2026-12-02 20:31:54.59
2650	bank:94237df89ccb:4:drainage vault	94237df89ccb	Drainage Vault	drainage vault	BANK	4	85	scraper	2026-12-02 20:31:54.59
2651	bank:94237df89ccb:5:cheese cellar	94237df89ccb	Cheese Cellar	cheese cellar	BANK	5	100	scraper	2026-12-02 20:31:54.59
2652	bank:94237df89ccb:5:blast furnace brick lining	94237df89ccb	Blast Furnace Brick Lining	blast furnace brick lining	BANK	5	100	scraper	2026-12-02 20:31:54.59
2653	bank:94237df89ccb:5:boiler setting wall	94237df89ccb	Boiler Setting Wall	boiler setting wall	BANK	5	100	scraper	2026-12-02 20:31:54.59
2654	bank:94237df89ccb:5:rocket mass heater	94237df89ccb	Rocket Mass Heater	rocket mass heater	BANK	5	100	scraper	2026-12-02 20:31:54.59
2655	bank:94237df89ccb:5:groin vault	94237df89ccb	Groin Vault	groin vault	BANK	5	100	scraper	2026-12-02 20:31:54.59
2656	bank:94237df89ccb:5:canal lock chamber	94237df89ccb	Canal Lock Chamber	canal lock chamber	BANK	5	100	scraper	2026-12-02 20:31:54.59
2657	bank:2hkgkg9wi4a5:0:tom cruise	2hkgkg9wi4a5	Tom Cruise	tom cruise	BANK	0	10	scraper	2026-12-02 20:31:55.627
2658	bank:2hkgkg9wi4a5:0:brad pitt	2hkgkg9wi4a5	Brad Pitt	brad pitt	BANK	0	10	scraper	2026-12-02 20:31:55.627
2659	bank:2hkgkg9wi4a5:0:leonardo dicaprio	2hkgkg9wi4a5	Leonardo DiCaprio	leonardo dicaprio	BANK	0	10	scraper	2026-12-02 20:31:55.627
2660	bank:2hkgkg9wi4a5:0:tom hanks	2hkgkg9wi4a5	Tom Hanks	tom hanks	BANK	0	10	scraper	2026-12-02 20:31:55.627
2661	bank:2hkgkg9wi4a5:0:johnny depp	2hkgkg9wi4a5	Johnny Depp	johnny depp	BANK	0	10	scraper	2026-12-02 20:31:55.627
2662	bank:2hkgkg9wi4a5:0:dwayne johnson	2hkgkg9wi4a5	Dwayne Johnson	dwayne johnson	BANK	0	10	scraper	2026-12-02 20:31:55.627
2663	bank:2hkgkg9wi4a5:0:will smith	2hkgkg9wi4a5	Will Smith	will smith	BANK	0	10	scraper	2026-12-02 20:31:55.627
2664	bank:2hkgkg9wi4a5:0:robert downey jr	2hkgkg9wi4a5	Robert Downey Jr.	robert downey jr	BANK	0	10	scraper	2026-12-02 20:31:55.627
2665	bank:2hkgkg9wi4a5:0:morgan freeman	2hkgkg9wi4a5	Morgan Freeman	morgan freeman	BANK	0	10	scraper	2026-12-02 20:31:55.627
2666	bank:2hkgkg9wi4a5:0:denzel washington	2hkgkg9wi4a5	Denzel Washington	denzel washington	BANK	0	10	scraper	2026-12-02 20:31:55.627
2667	bank:2hkgkg9wi4a5:1:keanu reeves	2hkgkg9wi4a5	Keanu Reeves	keanu reeves	BANK	1	15	scraper	2026-12-02 20:31:55.627
2668	bank:2hkgkg9wi4a5:1:ryan reynolds	2hkgkg9wi4a5	Ryan Reynolds	ryan reynolds	BANK	1	15	scraper	2026-12-02 20:31:55.627
2669	bank:2hkgkg9wi4a5:1:ryan gosling	2hkgkg9wi4a5	Ryan Gosling	ryan gosling	BANK	1	15	scraper	2026-12-02 20:31:55.627
2670	bank:2hkgkg9wi4a5:1:chris hemsworth	2hkgkg9wi4a5	Chris Hemsworth	chris hemsworth	BANK	1	15	scraper	2026-12-02 20:31:55.627
2671	bank:2hkgkg9wi4a5:1:chris evans	2hkgkg9wi4a5	Chris Evans	chris evans	BANK	1	15	scraper	2026-12-02 20:31:55.627
2672	bank:2hkgkg9wi4a5:1:tom holland	2hkgkg9wi4a5	Tom Holland	tom holland	BANK	1	15	scraper	2026-12-02 20:31:55.627
2673	bank:2hkgkg9wi4a5:1:adam sandler	2hkgkg9wi4a5	Adam Sandler	adam sandler	BANK	1	15	scraper	2026-12-02 20:31:55.627
2674	bank:2hkgkg9wi4a5:1:jim carrey	2hkgkg9wi4a5	Jim Carrey	jim carrey	BANK	1	15	scraper	2026-12-02 20:31:55.627
2675	bank:2hkgkg9wi4a5:1:samuel l jackson	2hkgkg9wi4a5	Samuel L. Jackson	samuel l jackson	BANK	1	15	scraper	2026-12-02 20:31:55.627
2676	bank:2hkgkg9wi4a5:1:matt damon	2hkgkg9wi4a5	Matt Damon	matt damon	BANK	1	15	scraper	2026-12-02 20:31:55.627
2677	bank:2hkgkg9wi4a5:2:chris pratt	2hkgkg9wi4a5	Chris Pratt	chris pratt	BANK	2	30	scraper	2026-12-02 20:31:55.627
2678	bank:2hkgkg9wi4a5:2:hugh jackman	2hkgkg9wi4a5	Hugh Jackman	hugh jackman	BANK	2	30	scraper	2026-12-02 20:31:55.627
2679	bank:2hkgkg9wi4a5:2:christian bale	2hkgkg9wi4a5	Christian Bale	christian bale	BANK	2	30	scraper	2026-12-02 20:31:55.627
2680	bank:2hkgkg9wi4a5:2:matthew mcconaughey	2hkgkg9wi4a5	Matthew McConaughey	matthew mcconaughey	BANK	2	30	scraper	2026-12-02 20:31:55.627
2681	bank:2hkgkg9wi4a5:2:ben affleck	2hkgkg9wi4a5	Ben Affleck	ben affleck	BANK	2	30	scraper	2026-12-02 20:31:55.627
2682	bank:2hkgkg9wi4a5:2:mark wahlberg	2hkgkg9wi4a5	Mark Wahlberg	mark wahlberg	BANK	2	30	scraper	2026-12-02 20:31:55.627
2683	bank:2hkgkg9wi4a5:2:arnold schwarzenegger	2hkgkg9wi4a5	Arnold Schwarzenegger	arnold schwarzenegger	BANK	2	30	scraper	2026-12-02 20:31:55.627
2684	bank:2hkgkg9wi4a5:2:sylvester stallone	2hkgkg9wi4a5	Sylvester Stallone	sylvester stallone	BANK	2	30	scraper	2026-12-02 20:31:55.627
2685	bank:2hkgkg9wi4a5:2:bruce willis	2hkgkg9wi4a5	Bruce Willis	bruce willis	BANK	2	30	scraper	2026-12-02 20:31:55.627
2686	bank:2hkgkg9wi4a5:2:jack nicholson	2hkgkg9wi4a5	Jack Nicholson	jack nicholson	BANK	2	30	scraper	2026-12-02 20:31:55.627
2687	bank:2hkgkg9wi4a5:3:daniel day lewis	2hkgkg9wi4a5	Daniel Day-Lewis	daniel day lewis	BANK	3	60	scraper	2026-12-02 20:31:55.627
2688	bank:2hkgkg9wi4a5:3:austin butler	2hkgkg9wi4a5	Austin Butler	austin butler	BANK	3	60	scraper	2026-12-02 20:31:55.627
2689	bank:2hkgkg9wi4a5:4:javier bardem	2hkgkg9wi4a5	Javier Bardem	javier bardem	BANK	4	85	scraper	2026-12-02 20:31:55.627
2690	bank:2hkgkg9wi4a5:4:mahershala ali	2hkgkg9wi4a5	Mahershala Ali	mahershala ali	BANK	4	85	scraper	2026-12-02 20:31:55.627
2691	bank:2hkgkg9wi4a5:4:oscar isaac	2hkgkg9wi4a5	Oscar Isaac	oscar isaac	BANK	4	85	scraper	2026-12-02 20:31:55.627
2692	bank:2hkgkg9wi4a5:4:adam driver	2hkgkg9wi4a5	Adam Driver	adam driver	BANK	4	85	scraper	2026-12-02 20:31:55.627
2693	bank:2hkgkg9wi4a5:4:paul mescal	2hkgkg9wi4a5	Paul Mescal	paul mescal	BANK	4	85	scraper	2026-12-02 20:31:55.627
2694	bank:2hkgkg9wi4a5:4:barry keoghan	2hkgkg9wi4a5	Barry Keoghan	barry keoghan	BANK	4	85	scraper	2026-12-02 20:31:55.627
2695	bank:2hkgkg9wi4a5:4:colin farrell	2hkgkg9wi4a5	Colin Farrell	colin farrell	BANK	4	85	scraper	2026-12-02 20:31:55.627
2696	bank:2hkgkg9wi4a5:4:jude law	2hkgkg9wi4a5	Jude Law	jude law	BANK	4	85	scraper	2026-12-02 20:31:55.627
2697	bank:2hkgkg9wi4a5:4:buster keaton	2hkgkg9wi4a5	Buster Keaton	buster keaton	BANK	4	85	scraper	2026-12-02 20:31:55.627
2698	bank:2hkgkg9wi4a5:5:john cazale	2hkgkg9wi4a5	John Cazale	john cazale	BANK	5	100	scraper	2026-12-02 20:31:55.627
2699	bank:2hkgkg9wi4a5:5:harry dean stanton	2hkgkg9wi4a5	Harry Dean Stanton	harry dean stanton	BANK	5	100	scraper	2026-12-02 20:31:55.627
2700	bank:2hkgkg9wi4a5:5:toshiro mifune	2hkgkg9wi4a5	Toshiro Mifune	toshiro mifune	BANK	5	100	scraper	2026-12-02 20:31:55.627
2701	bank:2hkgkg9wi4a5:5:max von sydow	2hkgkg9wi4a5	Max von Sydow	max von sydow	BANK	5	100	scraper	2026-12-02 20:31:55.627
2702	bank:2hkgkg9wi4a5:5:peter lorre	2hkgkg9wi4a5	Peter Lorre	peter lorre	BANK	5	100	scraper	2026-12-02 20:31:55.627
2703	bank:2hkgkg9wi4a5:5:lon chaney	2hkgkg9wi4a5	Lon Chaney	lon chaney	BANK	5	100	scraper	2026-12-02 20:31:55.627
2704	bank:2hkgkg9wi4a5:5:m emmet walsh	2hkgkg9wi4a5	M. Emmet Walsh	m emmet walsh	BANK	5	100	scraper	2026-12-02 20:31:55.627
2705	bank:2hkgkg9wi4a5:5:stellan skarsgard	2hkgkg9wi4a5	Stellan Skarsgård	stellan skarsgard	BANK	5	100	scraper	2026-12-02 20:31:55.627
2706	bank:2hkgkg9wi4a5:5:tony leung chiu wai	2hkgkg9wi4a5	Tony Leung Chiu-wai	tony leung chiu wai	BANK	5	100	scraper	2026-12-02 20:31:55.627
2707	bank:2hkgkg9wi4a5:5:klaus kinski	2hkgkg9wi4a5	Klaus Kinski	klaus kinski	BANK	5	100	scraper	2026-12-02 20:31:55.627
2708	bank:2rjczlfl6z4i:0:puma	2rjczlfl6z4i	Puma	puma	BANK	0	10	scraper	2026-12-02 20:31:56.54
2709	bank:2rjczlfl6z4i:0:ferrari	2rjczlfl6z4i	Ferrari	ferrari	BANK	0	10	scraper	2026-12-02 20:31:56.54
2710	bank:2rjczlfl6z4i:0:lacoste	2rjczlfl6z4i	Lacoste	lacoste	BANK	0	10	scraper	2026-12-02 20:31:56.54
2711	bank:2rjczlfl6z4i:0:jaguar	2rjczlfl6z4i	Jaguar	jaguar	BANK	0	10	scraper	2026-12-02 20:31:56.54
2712	bank:2rjczlfl6z4i:0:twitter	2rjczlfl6z4i	Twitter	twitter	BANK	0	10	scraper	2026-12-02 20:31:56.54
2713	bank:2rjczlfl6z4i:0:lamborghini	2rjczlfl6z4i	Lamborghini	lamborghini	BANK	0	10	scraper	2026-12-02 20:31:56.54
2714	bank:2rjczlfl6z4i:1:red bull	2rjczlfl6z4i	Red Bull	red bull	BANK	1	15	scraper	2026-12-02 20:31:56.54
2715	bank:2rjczlfl6z4i:1:peugeot	2rjczlfl6z4i	Peugeot	peugeot	BANK	1	15	scraper	2026-12-02 20:31:56.54
2716	bank:2rjczlfl6z4i:1:porsche	2rjczlfl6z4i	Porsche	porsche	BANK	1	15	scraper	2026-12-02 20:31:56.54
2717	bank:2rjczlfl6z4i:1:ram	2rjczlfl6z4i	Ram	ram	BANK	1	15	scraper	2026-12-02 20:31:56.54
2718	bank:2rjczlfl6z4i:1:ford mustang	2rjczlfl6z4i	Ford Mustang	ford mustang	BANK	1	15	scraper	2026-12-02 20:31:56.54
2719	bank:2rjczlfl6z4i:1:penguin books	2rjczlfl6z4i	Penguin Books	penguin books	BANK	1	15	scraper	2026-12-02 20:31:56.54
2720	bank:2rjczlfl6z4i:1:playboy	2rjczlfl6z4i	Playboy	playboy	BANK	1	15	scraper	2026-12-02 20:31:56.54
2721	bank:2rjczlfl6z4i:1:firefox	2rjczlfl6z4i	Firefox	firefox	BANK	1	15	scraper	2026-12-02 20:31:56.54
2722	bank:2rjczlfl6z4i:1:linux	2rjczlfl6z4i	Linux	linux	BANK	1	15	scraper	2026-12-02 20:31:56.54
2723	bank:2rjczlfl6z4i:1:wwf	2rjczlfl6z4i	WWF	wwf	BANK	1	15	scraper	2026-12-02 20:31:56.54
2724	bank:2rjczlfl6z4i:2:mack trucks	2rjczlfl6z4i	Mack Trucks	mack trucks	BANK	2	30	scraper	2026-12-02 20:31:56.54
2725	bank:2rjczlfl6z4i:2:lufthansa	2rjczlfl6z4i	Lufthansa	lufthansa	BANK	2	30	scraper	2026-12-02 20:31:56.54
2726	bank:2rjczlfl6z4i:2:merrill lynch	2rjczlfl6z4i	Merrill Lynch	merrill lynch	BANK	2	30	scraper	2026-12-02 20:31:56.54
2727	bank:2rjczlfl6z4i:2:the hartford	2rjczlfl6z4i	The Hartford	the hartford	BANK	2	30	scraper	2026-12-02 20:31:56.54
2728	bank:2rjczlfl6z4i:2:alfa romeo	2rjczlfl6z4i	Alfa Romeo	alfa romeo	BANK	2	30	scraper	2026-12-02 20:31:56.54
2729	bank:2rjczlfl6z4i:2:abarth	2rjczlfl6z4i	Abarth	abarth	BANK	2	30	scraper	2026-12-02 20:31:56.54
2730	bank:2rjczlfl6z4i:2:shelby	2rjczlfl6z4i	Shelby	shelby	BANK	2	30	scraper	2026-12-02 20:31:56.54
2731	bank:2rjczlfl6z4i:2:dodge viper	2rjczlfl6z4i	Dodge Viper	dodge viper	BANK	2	30	scraper	2026-12-02 20:31:56.54
2732	bank:2rjczlfl6z4i:2:holden	2rjczlfl6z4i	Holden	holden	BANK	2	30	scraper	2026-12-02 20:31:56.54
2733	bank:2rjczlfl6z4i:2:scania	2rjczlfl6z4i	Scania	scania	BANK	2	30	scraper	2026-12-02 20:31:56.54
2734	bank:2rjczlfl6z4i:3:pelikan	2rjczlfl6z4i	Pelikan	pelikan	BANK	3	60	scraper	2026-12-02 20:31:56.54
2735	bank:2rjczlfl6z4i:3:bantam books	2rjczlfl6z4i	Bantam Books	bantam books	BANK	3	60	scraper	2026-12-02 20:31:56.54
2736	bank:2rjczlfl6z4i:3:bitdefender	2rjczlfl6z4i	Bitdefender	bitdefender	BANK	3	60	scraper	2026-12-02 20:31:56.54
2737	bank:2rjczlfl6z4i:3:dreyfus	2rjczlfl6z4i	Dreyfus	dreyfus	BANK	3	60	scraper	2026-12-02 20:31:56.54
2738	bank:2rjczlfl6z4i:3:hadoop	2rjczlfl6z4i	Hadoop	hadoop	BANK	3	60	scraper	2026-12-02 20:31:56.54
2739	bank:2rjczlfl6z4i:3:kool	2rjczlfl6z4i	Kool	kool	BANK	3	60	scraper	2026-12-02 20:31:56.54
2740	bank:2rjczlfl6z4i:3:cow gate	2rjczlfl6z4i	Cow & Gate	cow gate	BANK	3	60	scraper	2026-12-02 20:31:56.54
2741	bank:2rjczlfl6z4i:3:red rooster	2rjczlfl6z4i	Red Rooster	red rooster	BANK	3	60	scraper	2026-12-02 20:31:56.54
2742	bank:2rjczlfl6z4i:3:leo beer	2rjczlfl6z4i	Leo Beer	leo beer	BANK	3	60	scraper	2026-12-02 20:31:56.54
2743	bank:2rjczlfl6z4i:3:kirin	2rjczlfl6z4i	Kirin	kirin	BANK	3	60	scraper	2026-12-02 20:31:56.54
2744	bank:2rjczlfl6z4i:4:chevrolet impala	2rjczlfl6z4i	Chevrolet Impala	chevrolet impala	BANK	4	85	scraper	2026-12-02 20:31:56.54
2745	bank:2rjczlfl6z4i:4:plymouth barracuda	2rjczlfl6z4i	Plymouth Barracuda	plymouth barracuda	BANK	4	85	scraper	2026-12-02 20:31:56.54
2746	bank:2rjczlfl6z4i:4:ford pinto	2rjczlfl6z4i	Ford Pinto	ford pinto	BANK	4	85	scraper	2026-12-02 20:31:56.54
2747	bank:2rjczlfl6z4i:4:amc eagle	2rjczlfl6z4i	AMC Eagle	amc eagle	BANK	4	85	scraper	2026-12-02 20:31:56.54
2748	bank:2rjczlfl6z4i:4:pontiac firebird	2rjczlfl6z4i	Pontiac Firebird	pontiac firebird	BANK	4	85	scraper	2026-12-02 20:31:56.54
2749	bank:2rjczlfl6z4i:5:borzoi books	2rjczlfl6z4i	Borzoi Books	borzoi books	BANK	5	100	scraper	2026-12-02 20:31:56.54
2750	bank:2rjczlfl6z4i:5:sunbeam tiger	2rjczlfl6z4i	Sunbeam Tiger	sunbeam tiger	BANK	5	100	scraper	2026-12-02 20:31:56.54
2751	bank:2rjczlfl6z4i:5:triumph stag	2rjczlfl6z4i	Triumph Stag	triumph stag	BANK	5	100	scraper	2026-12-02 20:31:56.54
2752	bank:1g6polnkzay5:0:bottle	1g6polnkzay5	Bottle	bottle	BANK	0	10	scraper	2026-12-02 20:31:57.44
2753	bank:1g6polnkzay5:0:guitar	1g6polnkzay5	Guitar	guitar	BANK	0	10	scraper	2026-12-02 20:31:57.44
2754	bank:1g6polnkzay5:0:violin	1g6polnkzay5	Violin	violin	BANK	0	10	scraper	2026-12-02 20:31:57.44
2755	bank:1g6polnkzay5:0:shirt	1g6polnkzay5	Shirt	shirt	BANK	0	10	scraper	2026-12-02 20:31:57.44
2756	bank:1g6polnkzay5:1:vase	1g6polnkzay5	Vase	vase	BANK	1	15	scraper	2026-12-02 20:31:57.44
2757	bank:1g6polnkzay5:1:sweater	1g6polnkzay5	Sweater	sweater	BANK	1	15	scraper	2026-12-02 20:31:57.44
2758	bank:1g6polnkzay5:1:flask	1g6polnkzay5	Flask	flask	BANK	1	15	scraper	2026-12-02 20:31:57.44
2759	bank:1g6polnkzay5:1:cello	1g6polnkzay5	Cello	cello	BANK	1	15	scraper	2026-12-02 20:31:57.44
2760	bank:1g6polnkzay5:1:bass guitar	1g6polnkzay5	Bass Guitar	bass guitar	BANK	1	15	scraper	2026-12-02 20:31:57.44
2761	bank:1g6polnkzay5:1:ukulele	1g6polnkzay5	Ukulele	ukulele	BANK	1	15	scraper	2026-12-02 20:31:57.44
2762	bank:1g6polnkzay5:1:banjo	1g6polnkzay5	Banjo	banjo	BANK	1	15	scraper	2026-12-02 20:31:57.44
2763	bank:1g6polnkzay5:1:statue	1g6polnkzay5	Statue	statue	BANK	1	15	scraper	2026-12-02 20:31:57.44
2764	bank:1g6polnkzay5:1:mannequin	1g6polnkzay5	Mannequin	mannequin	BANK	1	15	scraper	2026-12-02 20:31:57.44
2765	bank:1g6polnkzay5:1:doll	1g6polnkzay5	Doll	doll	BANK	1	15	scraper	2026-12-02 20:31:57.44
2766	bank:1g6polnkzay5:2:viola	1g6polnkzay5	Viola	viola	BANK	2	30	scraper	2026-12-02 20:31:57.44
2767	bank:1g6polnkzay5:2:double bass	1g6polnkzay5	Double Bass	double bass	BANK	2	30	scraper	2026-12-02 20:31:57.44
2768	bank:1g6polnkzay5:2:mandolin	1g6polnkzay5	Mandolin	mandolin	BANK	2	30	scraper	2026-12-02 20:31:57.44
2769	bank:1g6polnkzay5:2:jar	1g6polnkzay5	Jar	jar	BANK	2	30	scraper	2026-12-02 20:31:57.44
2770	bank:1g6polnkzay5:2:jug	1g6polnkzay5	Jug	jug	BANK	2	30	scraper	2026-12-02 20:31:57.44
2771	bank:1g6polnkzay5:2:decanter	1g6polnkzay5	Decanter	decanter	BANK	2	30	scraper	2026-12-02 20:31:57.44
2772	bank:1g6polnkzay5:2:hourglass	1g6polnkzay5	Hourglass	hourglass	BANK	2	30	scraper	2026-12-02 20:31:57.44
2773	bank:1g6polnkzay5:2:bowling pin	1g6polnkzay5	Bowling Pin	bowling pin	BANK	2	30	scraper	2026-12-02 20:31:57.44
2774	bank:1g6polnkzay5:2:robot	1g6polnkzay5	Robot	robot	BANK	2	30	scraper	2026-12-02 20:31:57.44
2775	bank:1g6polnkzay5:2:skeleton	1g6polnkzay5	Skeleton	skeleton	BANK	2	30	scraper	2026-12-02 20:31:57.44
2776	bank:1g6polnkzay5:3:lute	1g6polnkzay5	Lute	lute	BANK	3	60	scraper	2026-12-02 20:31:57.44
2777	bank:1g6polnkzay5:3:sitar	1g6polnkzay5	Sitar	sitar	BANK	3	60	scraper	2026-12-02 20:31:57.44
2778	bank:1g6polnkzay5:3:harp	1g6polnkzay5	Harp	harp	BANK	3	60	scraper	2026-12-02 20:31:57.44
2779	bank:1g6polnkzay5:3:saxophone	1g6polnkzay5	Saxophone	saxophone	BANK	3	60	scraper	2026-12-02 20:31:57.44
2780	bank:1g6polnkzay5:3:carafe	1g6polnkzay5	Carafe	carafe	BANK	3	60	scraper	2026-12-02 20:31:57.44
2781	bank:1g6polnkzay5:3:urn	1g6polnkzay5	Urn	urn	BANK	3	60	scraper	2026-12-02 20:31:57.44
2782	bank:1g6polnkzay5:3:amphora	1g6polnkzay5	Amphora	amphora	BANK	3	60	scraper	2026-12-02 20:31:57.44
2783	bank:1g6polnkzay5:3:thermos	1g6polnkzay5	Thermos	thermos	BANK	3	60	scraper	2026-12-02 20:31:57.44
2784	bank:1g6polnkzay5:3:light bulb	1g6polnkzay5	Light Bulb	light bulb	BANK	3	60	scraper	2026-12-02 20:31:57.44
2785	bank:1g6polnkzay5:3:balloon	1g6polnkzay5	Balloon	balloon	BANK	3	60	scraper	2026-12-02 20:31:57.44
2786	bank:1g6polnkzay5:4:balalaika	1g6polnkzay5	Balalaika	balalaika	BANK	4	85	scraper	2026-12-02 20:31:57.44
2787	bank:1g6polnkzay5:4:bouzouki	1g6polnkzay5	Bouzouki	bouzouki	BANK	4	85	scraper	2026-12-02 20:31:57.44
2788	bank:1g6polnkzay5:4:oud	1g6polnkzay5	Oud	oud	BANK	4	85	scraper	2026-12-02 20:31:57.44
2789	bank:1g6polnkzay5:4:shamisen	1g6polnkzay5	Shamisen	shamisen	BANK	4	85	scraper	2026-12-02 20:31:57.44
2790	bank:1g6polnkzay5:4:retort	1g6polnkzay5	Retort	retort	BANK	4	85	scraper	2026-12-02 20:31:57.44
2791	bank:1g6polnkzay5:4:scuba tank	1g6polnkzay5	Scuba Tank	scuba tank	BANK	4	85	scraper	2026-12-02 20:31:57.44
2792	bank:1g6polnkzay5:4:gooseneck trailer	1g6polnkzay5	Gooseneck Trailer	gooseneck trailer	BANK	4	85	scraper	2026-12-02 20:31:57.44
2793	bank:1g6polnkzay5:4:isthmus	1g6polnkzay5	Isthmus	isthmus	BANK	4	85	scraper	2026-12-02 20:31:57.44
2794	bank:1g6polnkzay5:5:erhu	1g6polnkzay5	Erhu	erhu	BANK	5	100	scraper	2026-12-02 20:31:57.44
2795	bank:1g6polnkzay5:5:charango	1g6polnkzay5	Charango	charango	BANK	5	100	scraper	2026-12-02 20:31:57.44
2796	bank:1g6polnkzay5:5:pipa	1g6polnkzay5	Pipa	pipa	BANK	5	100	scraper	2026-12-02 20:31:57.44
2797	bank:1g6polnkzay5:5:theorbo	1g6polnkzay5	Theorbo	theorbo	BANK	5	100	scraper	2026-12-02 20:31:57.44
2798	bank:1g6polnkzay5:5:viol	1g6polnkzay5	Viol	viol	BANK	5	100	scraper	2026-12-02 20:31:57.44
2799	bank:1g6polnkzay5:5:cavaquinho	1g6polnkzay5	Cavaquinho	cavaquinho	BANK	5	100	scraper	2026-12-02 20:31:57.44
2800	bank:1g6polnkzay5:5:tanpura	1g6polnkzay5	Tanpura	tanpura	BANK	5	100	scraper	2026-12-02 20:31:57.44
2801	bank:1g6polnkzay5:5:ampoule	1g6polnkzay5	Ampoule	ampoule	BANK	5	100	scraper	2026-12-02 20:31:57.44
2802	bank:1g6polnkzay5:5:cannon	1g6polnkzay5	Cannon	cannon	BANK	5	100	scraper	2026-12-02 20:31:57.44
2803	bank:1pt3573ujfz2:0:mare	1pt3573ujfz2	Mare	mare	BANK	0	10	scraper	2026-12-02 20:33:06.291
2804	bank:1pt3573ujfz2:0:club	1pt3573ujfz2	Club	club	BANK	0	10	scraper	2026-12-02 20:33:06.291
2805	bank:1pt3573ujfz2:0:light	1pt3573ujfz2	Light	light	BANK	0	10	scraper	2026-12-02 20:33:06.291
2806	bank:1pt3573ujfz2:0:time	1pt3573ujfz2	Time	time	BANK	0	10	scraper	2026-12-02 20:33:06.291
2807	bank:1pt3573ujfz2:0:life	1pt3573ujfz2	Life	life	BANK	0	10	scraper	2026-12-02 20:33:06.291
2808	bank:1pt3573ujfz2:0:gown	1pt3573ujfz2	Gown	gown	BANK	0	10	scraper	2026-12-02 20:33:06.291
2809	bank:1pt3573ujfz2:0:fall	1pt3573ujfz2	Fall	fall	BANK	0	10	scraper	2026-12-02 20:33:06.291
2810	bank:1pt3573ujfz2:0:shift	1pt3573ujfz2	Shift	shift	BANK	0	10	scraper	2026-12-02 20:33:06.291
2811	bank:1pt3573ujfz2:0:owl	1pt3573ujfz2	Owl	owl	BANK	0	10	scraper	2026-12-02 20:33:06.291
2812	bank:1pt3573ujfz2:0:stand	1pt3573ujfz2	Stand	stand	BANK	0	10	scraper	2026-12-02 20:33:06.291
2813	bank:1pt3573ujfz2:1:sky	1pt3573ujfz2	Sky	sky	BANK	1	15	scraper	2026-12-02 20:33:06.291
2814	bank:1pt3573ujfz2:1:vision	1pt3573ujfz2	Vision	vision	BANK	1	15	scraper	2026-12-02 20:33:06.291
2815	bank:1pt3573ujfz2:1:school	1pt3573ujfz2	School	school	BANK	1	15	scraper	2026-12-02 20:33:06.291
2816	bank:1pt3573ujfz2:1:shade	1pt3573ujfz2	Shade	shade	BANK	1	15	scraper	2026-12-02 20:33:06.291
2817	bank:1pt3573ujfz2:1:out	1pt3573ujfz2	Out	out	BANK	1	15	scraper	2026-12-02 20:33:06.291
2818	bank:1pt3573ujfz2:1:watch	1pt3573ujfz2	Watch	watch	BANK	1	15	scraper	2026-12-02 20:33:06.291
2819	bank:1pt3573ujfz2:1:terror	1pt3573ujfz2	Terror	terror	BANK	1	15	scraper	2026-12-02 20:33:06.291
2820	bank:1pt3573ujfz2:1:dress	1pt3573ujfz2	Dress	dress	BANK	1	15	scraper	2026-12-02 20:33:06.291
2821	bank:1pt3573ujfz2:1:shirt	1pt3573ujfz2	Shirt	shirt	BANK	1	15	scraper	2026-12-02 20:33:06.291
2822	bank:1pt3573ujfz2:1:sweats	1pt3573ujfz2	Sweats	sweats	BANK	1	15	scraper	2026-12-02 20:33:06.291
2823	bank:1pt3573ujfz2:2:crawler	1pt3573ujfz2	Crawler	crawler	BANK	2	30	scraper	2026-12-02 20:33:06.291
2824	bank:1pt3573ujfz2:2:hawk	1pt3573ujfz2	Hawk	hawk	BANK	2	30	scraper	2026-12-02 20:33:06.291
2825	bank:1pt3573ujfz2:2:train	1pt3573ujfz2	Train	train	BANK	2	30	scraper	2026-12-02 20:33:06.291
2826	bank:1pt3573ujfz2:2:bus	1pt3573ujfz2	Bus	bus	BANK	2	30	scraper	2026-12-02 20:33:06.291
2827	bank:1pt3573ujfz2:2:court	1pt3573ujfz2	Court	court	BANK	2	30	scraper	2026-12-02 20:33:06.291
2828	bank:1pt3573ujfz2:2:fever	1pt3573ujfz2	Fever	fever	BANK	2	30	scraper	2026-12-02 20:33:06.291
2829	bank:1pt3573ujfz2:2:in	1pt3573ujfz2	In	in	BANK	2	30	scraper	2026-12-02 20:33:06.291
2830	bank:1pt3573ujfz2:2:nurse	1pt3573ujfz2	Nurse	nurse	BANK	2	30	scraper	2026-12-02 20:33:06.291
2831	bank:1pt3573ujfz2:2:porter	1pt3573ujfz2	Porter	porter	BANK	2	30	scraper	2026-12-02 20:33:06.291
2832	bank:1pt3573ujfz2:2:spot	1pt3573ujfz2	Spot	spot	BANK	2	30	scraper	2026-12-02 20:33:06.291
2833	bank:1pt3573ujfz2:3:heron	1pt3573ujfz2	Heron	heron	BANK	3	60	scraper	2026-12-02 20:33:06.291
2834	bank:1pt3573ujfz2:3:soil	1pt3573ujfz2	Soil	soil	BANK	3	60	scraper	2026-12-02 20:33:06.291
2835	bank:1pt3573ujfz2:3:flight	1pt3573ujfz2	Flight	flight	BANK	3	60	scraper	2026-12-02 20:33:06.291
2836	bank:1pt3573ujfz2:3:clerk	1pt3573ujfz2	Clerk	clerk	BANK	3	60	scraper	2026-12-02 20:33:06.291
2837	bank:1pt3573ujfz2:4:safe	1pt3573ujfz2	Safe	safe	BANK	4	85	scraper	2026-12-02 20:33:06.291
2838	bank:1pt3573ujfz2:4:blind	1pt3573ujfz2	Blind	blind	BANK	4	85	scraper	2026-12-02 20:33:06.291
2839	bank:1pt3573ujfz2:4:ranger	1pt3573ujfz2	Ranger	ranger	BANK	4	85	scraper	2026-12-02 20:33:06.291
2840	bank:1pt3573ujfz2:4:monkey	1pt3573ujfz2	Monkey	monkey	BANK	4	85	scraper	2026-12-02 20:33:06.291
2841	bank:1pt3573ujfz2:5:shyamalan	1pt3573ujfz2	Shyamalan	shyamalan	BANK	5	100	scraper	2026-12-02 20:33:06.291
2842	bank:1pt3573ujfz2:5:letter	1pt3573ujfz2	Letter	letter	BANK	5	100	scraper	2026-12-02 20:33:06.291
2843	bank:1pt3573ujfz2:5:lizard	1pt3573ujfz2	Lizard	lizard	BANK	5	100	scraper	2026-12-02 20:33:06.291
2844	bank:1pt3573ujfz2:5:parrot	1pt3573ujfz2	Parrot	parrot	BANK	5	100	scraper	2026-12-02 20:33:06.291
2845	bank:1pt3573ujfz2:5:blooming	1pt3573ujfz2	Blooming	blooming	BANK	5	100	scraper	2026-12-02 20:33:06.291
\.


--
-- Data for Name: answers; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.answers (prompt_id, text, text_norm, value, tier, confirmations, contradictions, verified, created_at, updated_at) FROM stdin;
aqzz9h8dwcwd	Apple	apple	10	0	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Dell	dell	10	0	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	HP	hp	10	0	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Lenovo	lenovo	10	0	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Acer	acer	10	0	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Asus	asus	15	1	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Microsoft	microsoft	15	1	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Samsung	samsung	15	1	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Toshiba	toshiba	15	1	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Sony	sony	15	1	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Alienware	alienware	15	1	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	MSI	msi	15	1	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Gateway	gateway	15	1	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	IBM	ibm	15	1	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Compaq	compaq	15	1	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Fujitsu	fujitsu	30	2	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	AOpen	aopen	30	2	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Packard Bell	packard bell	30	2	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Razer	razer	30	2	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	LG	lg	30	2	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Panasonic	panasonic	30	2	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Sharp	sharp	30	2	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	NEC	nec	30	2	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Casio	casio	30	2	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Epson	epson	30	2	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Acer Aspire	acer aspire	60	3	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Acer Predator	acer predator	60	3	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Asus ROG	asus rog	60	3	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Asus VivoBook	asus vivobook	60	3	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
jxf9k2emjqaq	Gun	gun	10	0	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
aqzz9h8dwcwd	Asus ZenBook	asus zenbook	60	3	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Dell Inspiron	dell inspiron	60	3	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Dell XPS	dell xps	60	3	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Dell Alienware	dell alienware	60	3	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	HP Pavilion	hp pavilion	60	3	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	HP Envy	hp envy	60	3	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	TRS-80	trs 80	85	4	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Amiga	amiga	85	4	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	ZX Spectrum	zx spectrum	85	4	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Osborne	osborne	85	4	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Kaypro	kaypro	85	4	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Zenith	zenith	85	4	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Victor	victor	85	4	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Bendix	bendix	85	4	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Apricot	apricot	85	4	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Amstrad	amstrad	85	4	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	MITS	mits	100	5	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	IMSAI	imsai	100	5	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Vector Graphic	vector graphic	100	5	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Teleram	teleram	100	5	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Northgate	northgate	100	5	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	MicroBee	microbee	100	5	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Tatung	tatung	100	5	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Sord	sord	100	5	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	FM Towns	fm towns	100	5	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
aqzz9h8dwcwd	Amax	amax	100	5	1	0	t	2026-12-02 20:23:13.311	2026-12-02 20:23:13.585
11b9maeazi1i	Poker	poker	10	0	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
13xfv0jzc3o8	Zebra	zebra	10	0	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Tiger	tiger	10	0	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
1xmgfqnsbzjv	Water	water	10	0	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Coca-Cola	coca cola	10	0	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Pepsi	pepsi	10	0	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Sprite	sprite	10	0	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Red Bull	red bull	10	0	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Diet Coke	diet coke	15	1	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Coke Zero	coke zero	15	1	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Mountain Dew	mountain dew	15	1	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Dr Pepper	dr pepper	15	1	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Fanta	fanta	15	1	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	7 Up	7 up	15	1	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Monster Energy	monster energy	15	1	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Gatorade	gatorade	15	1	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	A&W Root Beer	a w root beer	15	1	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Canada Dry Ginger Ale	canada dry ginger ale	15	1	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Schweppes	schweppes	30	2	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Root Beer	root beer	30	2	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Cream Soda	cream soda	30	2	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Seltzer	seltzer	30	2	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	LaCroix	lacroix	30	2	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Perrier	perrier	30	2	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	San Pellegrino	san pellegrino	30	2	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	V8	v8	30	2	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Arizona Iced Tea	arizona iced tea	30	2	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Lipton Iced Tea	lipton iced tea	30	2	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Driftwood Beer	driftwood beer	60	3	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Tsingtao	tsingtao	60	3	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Amstel Light	amstel light	60	3	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Miller Genuine Draft	miller genuine draft	60	3	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Old Milwaukee	old milwaukee	60	3	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Rainier Beer	rainier beer	60	3	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Olympia Beer	olympia beer	60	3	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Schlitz	schlitz	60	3	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Hamm's	hamms	60	3	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Narragansett	narragansett	60	3	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Arnold Palmer	arnold palmer	85	4	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Peace Tea	peace tea	85	4	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Gold Peak Tea	gold peak tea	85	4	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Honest Tea	honest tea	85	4	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Pure Leaf	pure leaf	85	4	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Aloe Drink	aloe drink	85	4	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Calpico	calpico	85	4	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	IBC Root Beer	ibc root beer	85	4	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Virgil's Root Beer	virgils root beer	85	4	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1fl8wor1mwk1	English	english	10	0	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Spanish	spanish	10	0	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	French	french	10	0	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	German	german	10	0	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
13xfv0jzc3o8	Leopard	leopard	10	0	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
11b9maeazi1i	Zole	zole	100	5	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
1fl8wor1mwk1	Chinese	chinese	10	0	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Japanese	japanese	10	0	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Italian	italian	10	0	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Russian	russian	10	0	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Portuguese	portuguese	10	0	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Arabic	arabic	10	0	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Mandarin	mandarin	15	1	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Korean	korean	15	1	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Latin	latin	15	1	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Dutch	dutch	30	2	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Swedish	swedish	30	2	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Norwegian	norwegian	30	2	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Danish	danish	30	2	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Finnish	finnish	30	2	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Polish	polish	30	2	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Greek	greek	30	2	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Turkish	turkish	30	2	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Hebrew	hebrew	30	2	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Vietnamese	vietnamese	30	2	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Slovak	slovak	60	3	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Slovenian	slovenian	60	3	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Lithuanian	lithuanian	60	3	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Latvian	latvian	60	3	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Estonian	estonian	60	3	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Albanian	albanian	60	3	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Macedonian	macedonian	60	3	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Bosnian	bosnian	60	3	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Georgian	georgian	60	3	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Armenian	armenian	60	3	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Manx	manx	85	4	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Coptic	coptic	85	4	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Akkadian	akkadian	85	4	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Sumerian	sumerian	85	4	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Old Norse	old norse	85	4	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Old English	old english	85	4	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Church Slavonic	church slavonic	85	4	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Avestan	avestan	85	4	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Pali	pali	85	4	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Ge'ez	geez	85	4	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Toki Pona	toki pona	100	5	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Solresol	solresol	100	5	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Silbo Gomero	silbo gomero	100	5	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Piraha	piraha	100	5	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Ket	ket	100	5	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Nivkh	nivkh	100	5	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Tocharian	tocharian	100	5	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Hurrian	hurrian	100	5	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Elamite	elamite	100	5	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1fl8wor1mwk1	Tangut	tangut	100	5	1	0	t	2026-12-02 20:23:14.143	2026-12-02 20:23:14.195
1xmgfqnsbzjv	Jones Soda	jones soda	85	4	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Canned Kava Drink	canned kava drink	100	5	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Canned Krating Daeng	canned krating daeng	100	5	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Canned M-150	canned m 150	100	5	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Canned Shark Energy	canned shark energy	100	5	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Canned Game Fuel	canned game fuel	100	5	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Canned Spike Shooter	canned spike shooter	100	5	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Canned Hiball Energy	canned hiball energy	100	5	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Canned Guru Energy	canned guru energy	100	5	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Canned Xyience	canned xyience	100	5	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
1xmgfqnsbzjv	Canned Drift Energy	canned drift energy	100	5	1	0	t	2026-12-02 20:24:27.325	2026-12-02 20:24:27.466
pw52tf1fta59	Car	car	10	0	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Bus	bus	10	0	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Train	train	10	0	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Plane	plane	10	0	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Bicycle	bicycle	10	0	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Electric car	electric car	10	0	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Jeep	jeep	10	0	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Mountain bike	mountain bike	10	0	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Police car	police car	10	0	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Sailboat	sailboat	10	0	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Truck	truck	15	1	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Boat	boat	15	1	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Taxi	taxi	15	1	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Motorcycle	motorcycle	15	1	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Subway	subway	15	1	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Scooter	scooter	15	1	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Ship	ship	15	1	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Tram	tram	15	1	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Helicopter	helicopter	15	1	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Van	van	15	1	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Ferry	ferry	30	2	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
1nqygnw1w09z	Gold	gold	10	0	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Silver	silver	10	0	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Iron	iron	10	0	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Copper	copper	10	0	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Steel	steel	10	0	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Aluminium	aluminium	10	0	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Bronze	bronze	10	0	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Platinum	platinum	10	0	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Lead	lead	10	0	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Tin	tin	10	0	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Brass	brass	15	1	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Nickel	nickel	15	1	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Zinc	zinc	30	2	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Mercury	mercury	30	2	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Titanium	titanium	30	2	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Tungsten	tungsten	30	2	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Chromium	chromium	30	2	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Magnesium	magnesium	30	2	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Uranium	uranium	30	2	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Cobalt	cobalt	30	2	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Manganese	manganese	30	2	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Sodium	sodium	30	2	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Tantalum	tantalum	60	3	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Niobium	niobium	60	3	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Indium	indium	60	3	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Thallium	thallium	60	3	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Scandium	scandium	60	3	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Yttrium	yttrium	60	3	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Rubidium	rubidium	60	3	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Barium	barium	60	3	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Lanthanum	lanthanum	60	3	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Cerium	cerium	60	3	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Ruthenium	ruthenium	85	4	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Rhenium	rhenium	85	4	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Hafnium	hafnium	85	4	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Polonium	polonium	85	4	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Electrum	electrum	85	4	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Duralumin	duralumin	85	4	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Nichrome	nichrome	85	4	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Samarium	samarium	85	4	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Europium	europium	85	4	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Gadolinium	gadolinium	85	4	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Holmium	holmium	100	5	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Thulium	thulium	100	5	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Lutetium	lutetium	100	5	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Protactinium	protactinium	100	5	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
1nqygnw1w09z	Mu-Metal	mu metal	100	5	1	0	t	2026-12-02 20:23:15.134	2026-12-02 20:23:15.196
pw52tf1fta59	Skateboard	skateboard	30	2	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Cable Car	cable car	30	2	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Horse	horse	30	2	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Canoe	canoe	30	2	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Kayak	kayak	30	2	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Limousine	limousine	30	2	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Rickshaw	rickshaw	30	2	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Segway	segway	30	2	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Moped	moped	30	2	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Funicular	funicular	60	3	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Tuk Tuk	tuk tuk	60	3	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Gondola Lift	gondola lift	60	3	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
1292cj18s78b	Bird	bird	10	0	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Plane	plane	10	0	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Bat	bat	10	0	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Butterfly	butterfly	10	0	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Bee	bee	10	0	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Helicopter	helicopter	15	1	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Eagle	eagle	15	1	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Fly	fly	15	1	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Mosquito	mosquito	15	1	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Dragonfly	dragonfly	15	1	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Owl	owl	15	1	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Rocket	rocket	15	1	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
7103a4d4128d	Mane	mane	30	2	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
f35cae13c213	Boat Cover	boat cover	85	4	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Hobbit Door	hobbit door	100	5	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Photography Boom Arm	photography boom arm	100	5	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Scaffold Cross Brace	scaffold cross brace	100	5	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Arched Culvert	arched culvert	100	5	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Bimini Top	bimini top	100	5	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Spinnaker Pole	spinnaker pole	100	5	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Windsurfing Boom	windsurfing boom	100	5	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Queue Stanchion Belt	queue stanchion belt	100	5	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
1292cj18s78b	Kite	kite	15	1	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Superman	superman	15	1	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Hot Air Balloon	hot air balloon	15	1	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Hawk	hawk	30	2	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Falcon	falcon	30	2	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Pigeon	pigeon	30	2	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Dove	dove	30	2	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Sparrow	sparrow	30	2	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Seagull	seagull	30	2	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Crow	crow	30	2	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Parrot	parrot	30	2	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Swan	swan	30	2	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Goose	goose	30	2	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Albatross	albatross	60	3	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Kestrel	kestrel	60	3	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Osprey	osprey	60	3	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Heron	heron	60	3	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Stork	stork	60	3	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Crane	crane	60	3	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Swift	swift	60	3	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Swallow	swallow	60	3	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Kingfisher	kingfisher	60	3	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Woodpecker	woodpecker	60	3	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Lammergeier	lammergeier	85	4	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Potoo	potoo	85	4	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Wallcreeper	wallcreeper	85	4	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Frigatebird	frigatebird	85	4	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Bee Hummingbird	bee hummingbird	85	4	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Arctic Tern	arctic tern	85	4	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Bar-Headed Goose	bar headed goose	85	4	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Secretarybird	secretarybird	85	4	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Oilbird	oilbird	85	4	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Quetzal	quetzal	85	4	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Sharovipteryx	sharovipteryx	100	5	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Coelurosauravus	coelurosauravus	100	5	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Yi Qi	yi qi	100	5	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Volaticotherium	volaticotherium	100	5	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Paradise Tree Snake	paradise tree snake	100	5	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Alsomitra Seed	alsomitra seed	100	5	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Gliding Ant	gliding ant	100	5	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Twisted-Wing Parasite	twisted wing parasite	100	5	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Kytoon	kytoon	100	5	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
1292cj18s78b	Rockoon	rockoon	100	5	1	0	t	2026-12-02 20:23:16.054	2026-12-02 20:23:16.19
2i86c64e92tj	Gasoline	gasoline	10	0	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Paper	paper	10	0	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Wood	wood	10	0	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Alcohol	alcohol	10	0	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Oil	oil	10	0	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Propane	propane	10	0	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Matches	matches	10	0	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
pw52tf1fta59	Trolleybus	trolleybus	60	3	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Cable Railway	cable railway	60	3	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Seaplane	seaplane	60	3	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Barge	barge	60	3	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
7103a4d4128d	Hair	hair	10	0	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Thread	thread	10	0	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Floss	floss	10	0	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Yarn	yarn	10	0	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	String	string	10	0	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Rope	rope	10	0	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Jump Rope	jump rope	10	0	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Extension Cord	extension cord	10	0	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Charging Cable	charging cable	10	0	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Earbuds	earbuds	10	0	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Wig	wig	15	1	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Hair Extensions	hair extensions	15	1	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Ponytail	ponytail	15	1	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Braid	braid	15	1	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Beard	beard	15	1	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Doll Hair	doll hair	15	1	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Wool	wool	15	1	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Sewing Thread	sewing thread	15	1	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Embroidery Thread	embroidery thread	15	1	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Dental Floss	dental floss	15	1	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Hairpiece	hairpiece	30	2	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Embroidery Floss	embroidery floss	30	2	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	LED Strip	led strip	30	2	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Horse Reins	horse reins	30	2	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Bridle	bridle	30	2	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Pet Harness	pet harness	30	2	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Lanyard	lanyard	30	2	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Corset Laces	corset laces	30	2	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Suspenders	suspenders	30	2	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Horse Tail	horse tail	60	3	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Climbing Rope	climbing rope	60	3	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Rope Light	rope light	60	3	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Parachute Cord	parachute cord	60	3	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Paracord	paracord	60	3	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Anklet	anklet	60	3	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Prayer Beads	prayer beads	60	3	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Mala Beads	mala beads	60	3	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Watch Chain	watch chain	60	3	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Sash	sash	60	3	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Cast Net	cast net	100	5	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Lunge Line	lunge line	100	5	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Siphon Hose	siphon hose	100	5	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Parachute Lines	parachute lines	100	5	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
2i86c64e92tj	Lighter Fluid	lighter fluid	10	0	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Hairspray	hairspray	10	0	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Natural Gas	natural gas	15	1	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Kerosene	kerosene	15	1	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Butane	butane	15	1	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Diesel	diesel	15	1	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Rubbing Alcohol	rubbing alcohol	15	1	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Hydrogen	hydrogen	15	1	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Gunpowder	gunpowder	15	1	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Fireworks	fireworks	15	1	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Candle	candle	15	1	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Cardboard	cardboard	15	1	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Methane	methane	30	2	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Ethanol	ethanol	30	2	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Jet Fuel	jet fuel	30	2	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Napalm	napalm	30	2	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Dynamite	dynamite	30	2	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Straw	straw	30	2	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Dry Leaves	dry leaves	30	2	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Grass	grass	30	2	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Hair	hair	30	2	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Cotton	cotton	30	2	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	TNT	tnt	60	3	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Methanol	methanol	60	3	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Acetylene	acetylene	60	3	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Ether	ether	60	3	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Sawdust	sawdust	60	3	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Dryer Lint	dryer lint	60	3	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Tinder	tinder	60	3	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Kindling	kindling	60	3	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Firelighters	firelighters	60	3	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Sparklers	sparklers	60	3	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
7103a4d4128d	Camera Film	camera film	100	5	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Nebulizer Tubing	nebulizer tubing	100	5	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
7103a4d4128d	Warp Threads	warp threads	100	5	1	0	t	2026-12-02 20:24:28.162	2026-12-02 20:24:28.254
pw52tf1fta59	Dhow	dhow	60	3	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Sampan	sampan	60	3	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Jitney	jitney	60	3	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Horsecar	horsecar	85	4	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Ricksha	ricksha	85	4	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Bicitaxi	bicitaxi	85	4	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Palanquin	palanquin	85	4	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Sedan Chair	sedan chair	85	4	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Coracle	coracle	85	4	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Dinghy	dinghy	85	4	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Whaleboat	whaleboat	85	4	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Schooner	schooner	85	4	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Ketch	ketch	85	4	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Hansom Cab	hansom cab	100	5	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Land Yacht	land yacht	100	5	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Skycycle	skycycle	100	5	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Travois	travois	100	5	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Vaporetto	vaporetto	100	5	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Ropeway	ropeway	100	5	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Ski Tow	ski tow	100	5	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Horsebus	horsebus	100	5	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Manpowered Aircraft	manpowered aircraft	100	5	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
pw52tf1fta59	Charabanc	charabanc	100	5	1	0	t	2026-12-02 20:25:41.29	2026-12-02 20:25:41.356
13xfv0jzc3o8	Cheetah	cheetah	10	0	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Giraffe	giraffe	10	0	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Dalmatian	dalmatian	10	0	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Ladybug	ladybug	10	0	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
2i86c64e92tj	Benzene	benzene	85	4	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Toluene	toluene	85	4	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Nitroglycerin	nitroglycerin	85	4	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Greek Fire	greek fire	85	4	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Flash Paper	flash paper	85	4	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Thermite	thermite	85	4	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Rubber Cement	rubber cement	85	4	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Pine Resin	pine resin	85	4	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Hexane	hexane	100	5	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Pentane	pentane	100	5	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Xylene	xylene	100	5	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Carbon Disulfide	carbon disulfide	100	5	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Ethylene	ethylene	100	5	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Cordite	cordite	100	5	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Guncotton	guncotton	100	5	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Celluloid	celluloid	100	5	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Nitrate Film	nitrate film	100	5	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
2i86c64e92tj	Fatwood	fatwood	100	5	1	0	t	2026-12-02 20:23:17.03	2026-12-02 20:23:17.099
13xfv0jzc3o8	Skunk	skunk	10	0	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Jaguar	jaguar	10	0	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Bee	bee	10	0	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Bumblebee	bumblebee	15	1	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Hyena	hyena	15	1	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Chipmunk	chipmunk	15	1	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Raccoon	raccoon	15	1	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Okapi	okapi	15	1	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Snow Leopard	snow leopard	15	1	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Clownfish	clownfish	15	1	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Fawn	fawn	15	1	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Cow	cow	15	1	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Wasp	wasp	15	1	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Whale Shark	whale shark	30	2	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Badger	badger	30	2	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Ring-Tailed Lemur	ring tailed lemur	30	2	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Leopard Gecko	leopard gecko	30	2	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Poison Dart Frog	poison dart frog	30	2	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Coral Snake	coral snake	30	2	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Garter Snake	garter snake	30	2	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Angelfish	angelfish	30	2	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Lionfish	lionfish	30	2	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Yellowjacket	yellowjacket	30	2	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
1gk9zn9g52o2	Rolex	rolex	10	0	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Casio	casio	10	0	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Seiko	seiko	10	0	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Timex	timex	10	0	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Omega	omega	10	0	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Citizen	citizen	15	1	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	TAG Heuer	tag heuer	15	1	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Patek Philippe	patek philippe	15	1	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Longines	longines	15	1	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Bulova	bulova	15	1	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Cartier	cartier	15	1	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Garmin	garmin	15	1	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Swatch	swatch	15	1	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Breitling	breitling	15	1	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Tissot	tissot	15	1	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Hamilton	hamilton	30	2	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Tudor	tudor	30	2	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Fossil	fossil	30	2	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Michael Kors	michael kors	30	2	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Movado	movado	30	2	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Invicta	invicta	30	2	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Suunto	suunto	30	2	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Orient	orient	30	2	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1e5hn847qstr	Starbucks	starbucks	10	0	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Folgers	folgers	10	0	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Nescafe	nescafe	10	0	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Maxwell House	maxwell house	10	0	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Dunkin	dunkin	10	0	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1gk9zn9g52o2	Grand Seiko	grand seiko	30	2	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	IWC	iwc	30	2	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Rado	rado	60	3	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Mido	mido	60	3	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Zenith	zenith	60	3	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Oris	oris	60	3	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Raymond Weil	raymond weil	60	3	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Maurice Lacroix	maurice lacroix	60	3	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Alpina	alpina	60	3	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
13xfv0jzc3o8	Milk Snake	milk snake	60	3	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Gila Monster	gila monster	60	3	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Leopard Tortoise	leopard tortoise	60	3	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
1e5hn847qstr	Lavazza	lavazza	15	1	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Illy	illy	15	1	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Peets Coffee	peets coffee	15	1	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Costa Coffee	costa coffee	15	1	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Tim Hortons	tim hortons	15	1	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Jacobs	jacobs	15	1	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Kenco	kenco	15	1	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Carte Noire	carte noire	15	1	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Café Bustelo	cafe bustelo	15	1	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Gevalia	gevalia	15	1	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Taster's Choice	tasters choice	30	2	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Eight O'Clock Coffee	eight oclock coffee	30	2	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Hills Bros	hills bros	30	2	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Community Coffee	community coffee	30	2	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Chock Full O'Nuts	chock full onuts	30	2	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	McCafe	mccafe	30	2	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Death Wish Coffee	death wish coffee	30	2	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Green Mountain Coffee	green mountain coffee	30	2	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Newman's Own Organics	newmans own organics	30	2	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Folgers Classic Roast	folgers classic roast	30	2	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Café Pilon	cafe pilon	60	3	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Segafredo Zanetti	segafredo zanetti	60	3	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Vergnano	vergnano	60	3	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Caffè Vergnano	caffe vergnano	60	3	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Kimbo	kimbo	60	3	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Musetti	musetti	60	3	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Danesi	danesi	60	3	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Molinari	molinari	60	3	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Passalacqua	passalacqua	60	3	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Danone Coffee	danone coffee	60	3	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Boccia Caffè	boccia caffe	85	4	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Caffè Molinari	caffe molinari	85	4	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Caffè Chicco d'Oro	caffe chicco doro	85	4	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Caffè New York	caffe new york	85	4	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Mokambo	mokambo	85	4	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Caffè La Tazza d'Oro	caffe la tazza doro	85	4	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Caffè Trieste	caffe trieste	85	4	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Caffè Diemme	caffe diemme	85	4	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Caffè Rivera	caffe rivera	85	4	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Caffè Vergnano 1882	caffe vergnano 1882	85	4	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Torabika	torabika	100	5	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Kapal Api	kapal api	100	5	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	ABC Coffee	abc coffee	100	5	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Bonka	bonka	100	5	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Koffieboon	koffieboon	100	5	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Cafe Puro	cafe puro	100	5	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Kopiko 78	kopiko 78	100	5	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Oldtown White Coffee	oldtown white coffee	100	5	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Excelso	excelso	100	5	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1e5hn847qstr	Bun Coffee	bun coffee	100	5	1	0	t	2026-12-02 20:23:17.981	2026-12-02 20:23:18.046
1gk9zn9g52o2	Concord	concord	60	3	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Edox	edox	60	3	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Fortis	fortis	60	3	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Credor	credor	85	4	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Kurono Tokyo	kurono tokyo	85	4	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	H. Moser & Cie.	h moser cie	85	4	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Ulysse Nardin	ulysse nardin	85	4	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Vertu	vertu	85	4	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Halios	halios	85	4	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Traska	traska	85	4	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Vertex	vertex	85	4	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Gruen	gruen	85	4	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Gallet	gallet	85	4	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Greubel Forsey	greubel forsey	100	5	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	De Bethune	de bethune	100	5	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Urwerk	urwerk	100	5	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Romain Jerome	romain jerome	100	5	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	MB&F	mb f	100	5	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Kari Voutilainen	kari voutilainen	100	5	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Roger W. Smith	roger w smith	100	5	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Philippe Dufour	philippe dufour	100	5	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Hautlence	hautlence	100	5	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
1gk9zn9g52o2	Konstantin Chaykin	konstantin chaykin	100	5	1	0	t	2026-12-02 20:24:29.355	2026-12-02 20:24:29.5
13xfv0jzc3o8	Fire Salamander	fire salamander	60	3	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Spotted Salamander	spotted salamander	60	3	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Moorish Idol	moorish idol	60	3	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Zebra Mussel	zebra mussel	60	3	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Chital	chital	60	3	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Bongo	bongo	60	3	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Kudu	kudu	60	3	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Numbat	numbat	85	4	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
1aifdgn8ccn8	Sherlock Holmes	sherlock holmes	10	0	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Columbo	columbo	10	0	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Jessica Fletcher	jessica fletcher	10	0	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Veronica Mars	veronica mars	10	0	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Detective Pikachu	detective pikachu	15	1	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Adrian Monk	adrian monk	15	1	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	William Murdoch	william murdoch	15	1	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Inspector Gadget	inspector gadget	15	1	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Jane Rizzoli	jane rizzoli	15	1	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Luther	luther	15	1	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Jim Rockford	jim rockford	15	1	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Nero Wolfe	nero wolfe	15	1	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Lynley	lynley	15	1	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Harry Bosch	harry bosch	15	1	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Kojak	kojak	30	2	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Barnaby Jones	barnaby jones	30	2	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	The Mentalist	the mentalist	30	2	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Poirot	poirot	30	2	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Miss Marple	miss marple	30	2	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Frank Columbo	frank columbo	30	2	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Rizzoli and Isles	rizzoli and isles	30	2	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Ellery Queen	ellery queen	30	2	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Tom Barnaby	tom barnaby	30	2	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Taggart	taggart	30	2	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Mike Hammer	mike hammer	60	3	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Charlie Chan	charlie chan	60	3	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Banacek	banacek	60	3	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	The Equalizer	the equalizer	60	3	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Nash Bridges	nash bridges	60	3	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Cagney	cagney	60	3	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Lacey	lacey	60	3	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Christine Cagney	christine cagney	60	3	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Mary Beth Lacey	mary beth lacey	60	3	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Sledge Hammer	sledge hammer	60	3	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Van der Valk	van der valk	85	4	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Arsène Lupin	arsene lupin	85	4	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Mrs Columbo	mrs columbo	85	4	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Lord Peter Wimsey	lord peter wimsey	85	4	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Tony Hill	tony hill	85	4	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Clarice Starling	clarice starling	85	4	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Doyle	doyle	85	4	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	John Rebus	john rebus	85	4	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Ruth Calder	ruth calder	85	4	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Kavanagh	kavanagh	85	4	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	The Blue Knight	the blue knight	100	5	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Harry O	harry o	100	5	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	McMillan	mcmillan	100	5	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Tom Thorne	tom thorne	100	5	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Dalziel	dalziel	100	5	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Pascoe	pascoe	100	5	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
13xfv0jzc3o8	Margay	margay	85	4	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Nyala	nyala	85	4	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Zebra Shark	zebra shark	85	4	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Spotted Eagle Ray	spotted eagle ray	85	4	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Spotted Dolphin	spotted dolphin	85	4	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Banded Mongoose	banded mongoose	85	4	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Quoll	quoll	85	4	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Tiger Salamander	tiger salamander	85	4	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Hoverfly	hoverfly	85	4	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Zebra Duiker	zebra duiker	100	5	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Ringed Seal	ringed seal	100	5	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Thirteen-Lined Ground Squirrel	thirteen lined ground squirrel	100	5	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
13xfv0jzc3o8	Striped Possum	striped possum	100	5	1	0	t	2026-12-02 20:26:55.477	2026-12-02 20:26:55.569
1ll42k919tza	Dragon	dragon	10	0	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Pegasus	pegasus	10	0	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Phoenix	phoenix	10	0	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Griffin	griffin	10	0	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Fairy	fairy	10	0	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Angel	angel	10	0	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Harpy	harpy	10	0	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Sphinx	sphinx	10	0	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Wyvern	wyvern	15	1	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Hippogriff	hippogriff	15	1	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Cupid	cupid	15	1	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1aifdgn8ccn8	Roderick Alleyn	roderick alleyn	100	5	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Father Dowling	father dowling	100	5	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1aifdgn8ccn8	Catherine Cawood	catherine cawood	100	5	1	0	t	2026-12-02 20:23:18.955	2026-12-02 20:23:19.008
1ll42k919tza	Thunderbird	thunderbird	15	1	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
ec85a8b8c025	Keys	keys	10	0	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Keychain	keychain	10	0	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Buckle	buckle	10	0	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Tool	tool	10	0	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Keyring	keyring	15	1	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Key Ring	key ring	15	1	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Phone	phone	15	1	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Radio	radio	15	1	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Tape Measure	tape measure	15	1	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Phone Holster	phone holster	15	1	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Microphone	microphone	15	1	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Pocketknife	pocketknife	15	1	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Multitool	multitool	15	1	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Holster	holster	15	1	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Flashlight	flashlight	30	2	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Tool Pouch	tool pouch	30	2	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Walkie-Talkie	walkie talkie	30	2	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	ID Badge	id badge	30	2	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Belt Clip	belt clip	30	2	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Knife Sheath	knife sheath	30	2	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Pager	pager	30	2	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Tool Holder	tool holder	30	2	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Phone Case	phone case	30	2	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Body Camera	body camera	30	2	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Key Reel	key reel	60	3	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Radio Holster	radio holster	60	3	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Speaker Microphone	speaker microphone	60	3	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Action Camera	action camera	60	3	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Binoculars	binoculars	60	3	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Handheld GPS	handheld gps	60	3	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Power Bank	power bank	60	3	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Laser Measure	laser measure	60	3	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Wire Cutters	wire cutters	60	3	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Folding Saw	folding saw	60	3	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Belay Device	belay device	85	4	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Fishing Net	fishing net	85	4	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Helmet Clip	helmet clip	85	4	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Earplug Case	earplug case	85	4	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Fly Box	fly box	85	4	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Line Cutter	line cutter	85	4	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Zip Tie Holder	zip tie holder	85	4	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Ticket Pouch	ticket pouch	85	4	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Collapsible Dog Bowl	collapsible dog bowl	85	4	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Memory Card Case	memory card case	85	4	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Satellite Messenger	satellite messenger	100	5	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Continuous Glucose Monitor Receiver	continuous glucose monitor receiver	100	5	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Ice Screw Holder	ice screw holder	100	5	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Archery Release Aid	archery release aid	100	5	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Ticket Punch	ticket punch	100	5	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Dog Training Clicker	dog training clicker	100	5	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
ec85a8b8c025	Rangefinder Case	rangefinder case	100	5	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
1ll42k919tza	Roc	roc	15	1	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Gargoyle	gargoyle	15	1	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Siren	siren	30	2	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Valkyrie	valkyrie	30	2	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Cockatrice	cockatrice	30	2	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Pixie	pixie	30	2	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Sprite	sprite	30	2	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Cherub	cherub	30	2	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Seraph	seraph	30	2	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Garuda	garuda	30	2	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Quetzalcoatl	quetzalcoatl	30	2	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Alicorn	alicorn	30	2	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Fenghuang	fenghuang	60	3	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Lamassu	lamassu	60	3	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Anzu	anzu	60	3	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Ziz	ziz	60	3	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Bennu	bennu	60	3	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Huma bird	huma bird	60	3	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Manticore	manticore	60	3	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Peryton	peryton	60	3	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Amphiptere	amphiptere	60	3	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Stymphalian bird	stymphalian bird	60	3	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
ec85a8b8c025	Film Canister	film canister	100	5	1	0	t	2026-12-02 20:24:30.109	2026-12-02 20:24:30.186
1ll42k919tza	Peri	peri	85	4	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Alkonost	alkonost	85	4	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Sirin	sirin	85	4	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Gamayun	gamayun	85	4	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Pixiu	pixiu	85	4	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Piasa	piasa	85	4	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Camazotz	camazotz	85	4	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Ahool	ahool	85	4	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Caladrius	caladrius	85	4	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Vishap	vishap	85	4	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Batsquatch	batsquatch	100	5	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Itsumade	itsumade	100	5	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Bar Juchne	bar juchne	100	5	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Hakawai	hakawai	100	5	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Kongamato	kongamato	100	5	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Olitiau	olitiau	100	5	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Jingwei	jingwei	100	5	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Feilian	feilian	100	5	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Minokawa	minokawa	100	5	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
1ll42k919tza	Sarimanok	sarimanok	100	5	1	0	t	2026-12-02 20:25:42.034	2026-12-02 20:25:42.095
39ea7n193y5o	Slam Dunk	slam dunk	10	0	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Kickflip	kickflip	10	0	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Backflip	backflip	10	0	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Ollie	ollie	10	0	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Touchdown	touchdown	10	0	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Home Run	home run	10	0	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Crossover	crossover	15	1	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
bf6e3f034965	Key	key	10	0	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	House Key	house key	10	0	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Car Key	car key	10	0	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Spare Key	spare key	10	0	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Remote Key Fob	remote key fob	10	0	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Garage Door Opener	garage door opener	10	0	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Keychain	keychain	10	0	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Car Remote	car remote	10	0	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Locker Key	locker key	15	1	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Mailbox Key	mailbox key	15	1	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Flat Key	flat key	15	1	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Motorcycle Key	motorcycle key	15	1	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Key Fob	key fob	15	1	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Car Fob	car fob	15	1	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Garage Remote	garage remote	15	1	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Gate Opener Remote	gate opener remote	15	1	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Car Alarm Fob	car alarm fob	15	1	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Car Starter Remote	car starter remote	15	1	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Bike Lock Key	bike lock key	30	2	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Bicycle Key	bicycle key	30	2	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
39ea7n193y5o	Alley-Oop	alley oop	15	1	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Hat Trick	hat trick	15	1	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Bicycle Kick	bicycle kick	15	1	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Ace	ace	15	1	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Hail Mary	hail mary	15	1	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Spin Move	spin move	15	1	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Juke	juke	15	1	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Stiff Arm	stiff arm	15	1	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Hurdle	hurdle	15	1	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Rabona	rabona	30	2	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Elastico	elastico	30	2	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Cruyff Turn	cruyff turn	30	2	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Maradona Turn	maradona turn	30	2	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Step-Over	step over	30	2	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Seal Dribble	seal dribble	30	2	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Sombrero Flick	sombrero flick	30	2	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Scorpion Kick	scorpion kick	30	2	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Diving Header	diving header	30	2	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Backheel	backheel	30	2	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Panenka	panenka	60	3	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
nk079zlaz20m	Badminton	badminton	10	0	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Cross-Country Running	cross country running	10	0	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
z8p7ua1h2jr7	Hand	hand	10	0	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Head	head	10	0	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Foot	foot	10	0	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Face	face	10	0	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Eye	eye	10	0	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Elbow	elbow	15	1	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
39ea7n193y5o	Philly Shell	philly shell	60	3	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Peek-a-Boo	peek a boo	60	3	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Shoulder Roll	shoulder roll	60	3	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
bf6e3f034965	Padlock Key	padlock key	30	2	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Hotel Room Key	hotel room key	30	2	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Van Key	van key	30	2	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Scooter Key	scooter key	30	2	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Boat Key	boat key	30	2	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Filing Cabinet Key	filing cabinet key	30	2	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Cabinet Key	cabinet key	30	2	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	YubiKey	yubikey	30	2	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Postbox Key	postbox key	60	3	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Store Key	store key	60	3	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Truck Key	truck key	60	3	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	RV Key	rv key	60	3	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Trailer Key	trailer key	60	3	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Suitcase Key	suitcase key	60	3	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Toolbox Key	toolbox key	60	3	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Cash Box Key	cash box key	60	3	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Skeleton Key	skeleton key	60	3	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Safe Key	safe key	60	3	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Luggage Key	luggage key	85	4	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Vending Machine Key	vending machine key	85	4	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Blank Key	blank key	85	4	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Amigurumi Doll	amigurumi doll	85	4	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Crochet Flower	crochet flower	85	4	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Emergency Contact Tag	emergency contact tag	85	4	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Car Wash Membership Tag	car wash membership tag	85	4	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Clip Light	clip light	85	4	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Glow Capsule	glow capsule	85	4	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Emergency Strobe	emergency strobe	85	4	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Clock Winding Key	clock winding key	100	5	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Fire Box Key	fire box key	100	5	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Cash Capsule	cash capsule	100	5	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Tritium Glow Tag	tritium glow tag	100	5	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Waterproof Match Safe	waterproof match safe	100	5	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Golf Divot Tool	golf divot tool	100	5	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
bf6e3f034965	Fishing Scale	fishing scale	100	5	1	0	t	2026-12-02 20:24:31.079	2026-12-02 20:24:31.181
nk079zlaz20m	Golf	golf	10	0	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Running	running	10	0	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Swimming	swimming	10	0	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Tennis	tennis	10	0	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Mixed Martial Arts	mixed martial arts	10	0	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	5K Run	5k run	15	1	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Archery	archery	15	1	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Bouldering	bouldering	15	1	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Bowling	bowling	15	1	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Boxing	boxing	15	1	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Chess	chess	15	1	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Cycling	cycling	15	1	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Diving	diving	15	1	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Figure Skating	figure skating	15	1	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Gymnastics	gymnastics	15	1	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Disc Golf	disc golf	30	2	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Lawn Bowls	lawn bowls	30	2	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Show Jumping	show jumping	30	2	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Shot Put	shot put	30	2	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Javelin Throw	javelin throw	30	2	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Bowls	bowls	30	2	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Skeleton	skeleton	60	3	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Submission Wrestling	submission wrestling	60	3	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Jai alai	jai alai	60	3	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Bar Billiards	bar billiards	85	4	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	FITASC Sporting	fitasc sporting	100	5	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Goat Tying	goat tying	100	5	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Jam Skating	jam skating	100	5	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Mountain Bike Orienteering	mountain bike orienteering	100	5	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Pedestrianism	pedestrianism	100	5	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Radio Orienteering	radio orienteering	100	5	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Saddle Seat	saddle seat	100	5	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
nk079zlaz20m	Underwater Golf	underwater golf	100	5	1	0	t	2026-12-02 20:25:42.952	2026-12-02 20:25:42.986
z8p7ua1h2jr7	Ankle	ankle	15	1	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Stomach	stomach	15	1	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Cheek	cheek	15	1	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Ear	ear	30	2	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Knee	knee	30	2	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Throat	throat	30	2	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Finger	finger	30	2	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Navel	navel	30	2	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Spine	spine	30	2	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Temple	temple	30	2	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
f35cae13c213	Camera Jib Arm	camera jib arm	100	5	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Doorway	doorway	10	0	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Table	table	10	0	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Low Ceiling	low ceiling	15	1	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Desk	desk	15	1	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Bed	bed	15	1	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Tree Branch	tree branch	15	1	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Clothesline	clothesline	15	1	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Door Frame	door frame	15	1	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Canopy	canopy	15	1	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Low Bridge	low bridge	15	1	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Monkey Bars	monkey bars	15	1	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Dining Table	dining table	15	1	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Low Branch	low branch	30	2	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Archway	archway	30	2	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Fallen Tree	fallen tree	30	2	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Spruce Branches	spruce branches	30	2	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Weeping Willow	weeping willow	30	2	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Garden Arbor	garden arbor	30	2	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Hanging Laundry	hanging laundry	30	2	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Hanging Sheet	hanging sheet	30	2	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Clothes Rack	clothes rack	30	2	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Closet Rod	closet rod	30	2	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Bunk Bed Frame	bunk bed frame	60	3	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Log	log	60	3	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Willow Branches	willow branches	60	3	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Palm Frond	palm frond	60	3	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Garden Trellis	garden trellis	60	3	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Rose Arch	rose arch	60	3	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Pergola Crossbeam	pergola crossbeam	60	3	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Vine Trellis	vine trellis	60	3	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Trellis	trellis	60	3	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Towel	towel	60	3	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Drying Rack Bar	drying rack bar	85	4	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Duvet Cover	duvet cover	85	4	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Shelf Bracket	shelf bracket	85	4	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Floor Joist	floor joist	85	4	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Screen Door Frame	screen door frame	85	4	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Café Menu Sign	cafe menu sign	85	4	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Roof Rack Crossbar	roof rack crossbar	85	4	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Dock Crossbeam	dock crossbeam	85	4	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
f35cae13c213	Deck Joist	deck joist	85	4	1	0	t	2026-12-02 20:24:32.034	2026-12-02 20:24:32.125
z8p7ua1h2jr7	Mouth	mouth	30	2	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Nose	nose	30	2	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Pelvis	pelvis	30	2	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Sternum	sternum	60	3	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Septum	septum	60	3	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Tarsus	tarsus	60	3	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Myelin	myelin	60	3	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Sclera	sclera	60	3	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Cervix	cervix	60	3	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Philtrum	philtrum	85	4	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Incus	incus	85	4	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Stapes	stapes	85	4	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Pinna	pinna	85	4	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Labrum	labrum	100	5	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Rachis	rachis	100	5	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Vomer	vomer	100	5	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
z8p7ua1h2jr7	Styloid	styloid	100	5	1	0	t	2026-12-02 20:26:56.356	2026-12-02 20:26:56.403
39ea7n193y5o	Bolo Punch	bolo punch	60	3	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Corkscrew Punch	corkscrew punch	60	3	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Liver Shot	liver shot	60	3	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Check Hook	check hook	60	3	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Ali Shuffle	ali shuffle	60	3	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Spinning Elbow	spinning elbow	60	3	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Produnova	produnova	85	4	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Shaposhnikova	shaposhnikova	85	4	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Moors	moors	85	4	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Def	def	85	4	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Peruvian Necktie	peruvian necktie	85	4	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Ezekiel Choke	ezekiel choke	85	4	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Sumi Gaeshi	sumi gaeshi	85	4	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Ura Nage	ura nage	85	4	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Gazelle Punch	gazelle punch	85	4	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Lien Air	lien air	85	4	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Silivas	silivas	100	5	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Gogoplata	gogoplata	100	5	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Kani Basami	kani basami	100	5	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Biles II	biles ii	100	5	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Yurchenko Double Pike	yurchenko double pike	100	5	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
q4wprg1j3mym	Clownfish	clownfish	10	0	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Angelfish	angelfish	10	0	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Parrotfish	parrotfish	10	0	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
18kk8m11cxxm	Gecko	gecko	10	0	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Iguana	iguana	10	0	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Chameleon	chameleon	10	0	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Anole	anole	10	0	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Skink	skink	10	0	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Monitor Lizard	monitor lizard	15	1	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Gila Monster	gila monster	15	1	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Basilisk	basilisk	15	1	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Uromastyx	uromastyx	15	1	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Frilled Lizard	frilled lizard	15	1	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Horned Lizard	horned lizard	15	1	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Blue-Tongued Skink	blue tongued skink	15	1	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Glass Lizard	glass lizard	15	1	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Alligator Lizard	alligator lizard	15	1	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Agama	agama	15	1	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Bearded Dragon	bearded dragon	30	2	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Green Iguana	green iguana	30	2	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Leopard Gecko	leopard gecko	30	2	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Crested Gecko	crested gecko	30	2	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Tokay Gecko	tokay gecko	30	2	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Desert Iguana	desert iguana	30	2	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Jackson's Chameleon	jacksons chameleon	30	2	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Veiled Chameleon	veiled chameleon	30	2	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Savannah Monitor	savannah monitor	30	2	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Nile Monitor	nile monitor	30	2	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Green Basilisk	green basilisk	60	3	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Brown Basilisk	brown basilisk	60	3	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Crocodile Skink	crocodile skink	60	3	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	King Snake Skink	king snake skink	60	3	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Northern Alligator Lizard	northern alligator lizard	60	3	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Southern Alligator Lizard	southern alligator lizard	60	3	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Western Fence Lizard	western fence lizard	60	3	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Eastern Fence Lizard	eastern fence lizard	60	3	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Round-Tailed Horned Lizard	round tailed horned lizard	60	3	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Desert Horned Lizard	desert horned lizard	60	3	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Yucatan Spiny-Tailed Iguana	yucatan spiny tailed iguana	85	4	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Black Spiny-Tailed Iguana	black spiny tailed iguana	85	4	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Grand Cayman Blue Iguana	grand cayman blue iguana	85	4	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Fiji Crested Iguana	fiji crested iguana	85	4	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Anegada Ground Iguana	anegada ground iguana	85	4	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Lesser Antillean Iguana	lesser antillean iguana	85	4	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Brachylophus	brachylophus	85	4	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Dipsosaurus	dipsosaurus	85	4	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Uma	uma	85	4	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Xantusia	xantusia	85	4	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Pygopus	pygopus	100	5	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Aprasia	aprasia	100	5	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Lialis Burtonis	lialis burtonis	100	5	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Anniella	anniella	100	5	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Lanthanotus	lanthanotus	100	5	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Beverly's Skink	beverlys skink	100	5	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
q4wprg1j3mym	Butterflyfish	butterflyfish	15	1	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Lionfish	lionfish	15	1	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Moray Eel	moray eel	15	1	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Maroon Clownfish	maroon clownfish	15	1	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Grouper	grouper	30	2	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Damselfish	damselfish	30	2	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Wrasse	wrasse	30	2	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Surgeonfish	surgeonfish	30	2	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Blue Tang	blue tang	30	2	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Triggerfish	triggerfish	30	2	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Pufferfish	pufferfish	30	2	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Reef Shark	reef shark	30	2	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Tang	tang	30	2	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Yellow Tang	yellow tang	60	3	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Boxfish	boxfish	60	3	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Goby	goby	60	3	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Blenny	blenny	60	3	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Snapper	snapper	60	3	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Seahorse	seahorse	60	3	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
18kk8m11cxxm	Sierra Juarez Worm Lizard	sierra juarez worm lizard	100	5	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Cuban Night Lizard	cuban night lizard	100	5	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Smaug Giganteus	smaug giganteus	100	5	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
18kk8m11cxxm	Pygmy blue-tongue	pygmy blue tongue	100	5	1	0	t	2026-12-02 20:24:32.895	2026-12-02 20:24:32.936
q4wprg1j3mym	Scorpionfish	scorpionfish	60	3	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Stonefish	stonefish	60	3	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Blacktip Reef Shark	blacktip reef shark	60	3	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Whitetip Reef Shark	whitetip reef shark	60	3	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Trumpetfish	trumpetfish	85	4	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Cardinalfish	cardinalfish	85	4	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Hogfish	hogfish	85	4	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Filefish	filefish	85	4	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Squirrelfish	squirrelfish	85	4	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Batfish	batfish	85	4	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Anthias	anthias	85	4	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Pipefish	pipefish	85	4	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Frogfish	frogfish	85	4	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Wobbegong	wobbegong	85	4	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Cornetfish	cornetfish	100	5	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Fusilier	fusilier	100	5	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Soldierfish	soldierfish	100	5	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Hawkfish	hawkfish	100	5	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Dottyback	dottyback	100	5	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Zebra Shark	zebra shark	100	5	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Bamboo Shark	bamboo shark	100	5	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Garden Eel	garden eel	100	5	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Rock Beauty	rock beauty	100	5	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
q4wprg1j3mym	Sharpnose Puffer	sharpnose puffer	100	5	1	0	t	2026-12-02 20:25:43.94	2026-12-02 20:25:43.98
3o70eabbr6zt	Pillow	pillow	10	0	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Blanket	blanket	10	0	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Cotton Ball	cotton ball	15	1	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Kitten	kitten	15	1	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Teddy Bear	teddy bear	15	1	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Marshmallow	marshmallow	15	1	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Feather	feather	15	1	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Cloud	cloud	15	1	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Fur	fur	30	2	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Bread	bread	30	2	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Velvet	velvet	30	2	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Silk	silk	30	2	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Cashmere	cashmere	30	2	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Butter	butter	30	2	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Rabbit	rabbit	30	2	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Down Feather	down feather	60	3	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Fleece	fleece	60	3	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Memory Foam	memory foam	60	3	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Play-Doh	play doh	60	3	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Slipper	slipper	60	3	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Moss	moss	60	3	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Tofu	tofu	60	3	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Chinchilla	chinchilla	100	5	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Angora Wool	angora wool	100	5	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
3o70eabbr6zt	Chamois Leather	chamois leather	100	5	1	0	t	2026-12-02 20:26:57.294	2026-12-02 20:26:57.342
39ea7n193y5o	Shushunova	shushunova	100	5	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Korbut Flip	korbut flip	100	5	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
39ea7n193y5o	Tsukahara Double Pike	tsukahara double pike	100	5	1	0	t	2026-12-02 20:28:10.835	2026-12-02 20:28:11.009
11b9maeazi1i	Solitaire	solitaire	10	0	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Blackjack	blackjack	10	0	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Rummy	rummy	10	0	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Bridge	bridge	10	0	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
jxf9k2emjqaq	Knife	knife	10	0	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Sword	sword	10	0	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Bow and Arrow	bow and arrow	10	0	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Bomb	bomb	10	0	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Spear	spear	10	0	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Axe	axe	10	0	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Rifle	rifle	10	0	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Pistol	pistol	10	0	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Grenade	grenade	10	0	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Shotgun	shotgun	15	1	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Dagger	dagger	15	1	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Machine Gun	machine gun	15	1	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Crossbow	crossbow	15	1	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Nuclear Bomb	nuclear bomb	15	1	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Missile	missile	15	1	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
19u6jh7wfej2	Pork Sausage	pork sausage	10	0	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Bratwurst	bratwurst	10	0	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
jxf9k2emjqaq	Club	club	15	1	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Baseball Bat	baseball bat	15	1	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Mace	mace	15	1	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
1bk8vo27n6mz	Shelf	shelf	10	0	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Cabinet	cabinet	10	0	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Drawer	drawer	10	0	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Dresser	dresser	10	0	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Closet	closet	10	0	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Cupboard	cupboard	15	1	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Bookcase	bookcase	15	1	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Wardrobe	wardrobe	15	1	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Chest	chest	15	1	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Trunk	trunk	15	1	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Armoire	armoire	15	1	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Box	box	15	1	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Bin	bin	15	1	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Basket	basket	15	1	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Bookshelf	bookshelf	30	2	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Sideboard	sideboard	30	2	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Hutch	hutch	30	2	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Credenza	credenza	30	2	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Buffet	buffet	30	2	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Filing Cabinet	filing cabinet	30	2	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Storage Ottoman	storage ottoman	30	2	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	TV Stand	tv stand	30	2	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Media Console	media console	30	2	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	File Cabinet	file cabinet	30	2	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Ottoman	ottoman	60	3	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Truckle Bed	truckle bed	60	3	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Bureau	bureau	60	3	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Dry Sink	dry sink	60	3	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Pie Safe	pie safe	60	3	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Hoosier Cabinet	hoosier cabinet	60	3	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Spice Cabinet	spice cabinet	60	3	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Wall Unit	wall unit	60	3	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Storage Wardrobe	storage wardrobe	60	3	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Corner Cabinet	corner cabinet	60	3	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Stacking Cabinet	stacking cabinet	85	4	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Tambour Cabinet	tambour cabinet	85	4	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Barrister Bookcase	barrister bookcase	85	4	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Collecting Cabinet	collecting cabinet	85	4	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Mise En Place Cart	mise en place cart	85	4	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Butler Tray Stand	butler tray stand	85	4	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Canterbury	canterbury	85	4	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Cabinetmaker's Chest	cabinetmakers chest	85	4	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Campaign Chest	campaign chest	85	4	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Coffer	coffer	85	4	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Dower Chest	dower chest	100	5	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Muniment Chest	muniment chest	100	5	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Clothes Press	clothes press	100	5	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Scriban	scriban	100	5	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Boulle Cabinet	boulle cabinet	100	5	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Vargueno	vargueno	100	5	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Cha Tansu	cha tansu	100	5	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Almirah	almirah	100	5	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Kist	kist	100	5	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
1bk8vo27n6mz	Herbarium Cabinet	herbarium cabinet	100	5	1	0	t	2026-12-02 20:25:44.861	2026-12-02 20:25:44.963
jxf9k2emjqaq	Cannon	cannon	15	1	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Revolver	revolver	30	2	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Sniper Rifle	sniper rifle	30	2	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Nunchucks	nunchucks	30	2	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Katana	katana	30	2	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Whip	whip	30	2	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Slingshot	slingshot	30	2	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Catapult	catapult	30	2	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Sling	sling	30	2	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Bazooka	bazooka	30	2	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Rocket Launcher	rocket launcher	30	2	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Blowgun	blowgun	60	3	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Halberd	halberd	60	3	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Flail	flail	60	3	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Broadsword	broadsword	60	3	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Trebuchet	trebuchet	60	3	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Battering Ram	battering ram	60	3	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
1am5rjzscgmb	Paper	paper	10	0	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Book	book	10	0	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Newspaper	newspaper	10	0	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Letter	letter	10	0	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
jxf9k2emjqaq	Pike	pike	60	3	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Mortar	mortar	60	3	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Howitzer	howitzer	60	3	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Harpoon	harpoon	60	3	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Kukri	kukri	85	4	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
1am5rjzscgmb	Envelope	envelope	10	0	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Notebook	notebook	15	1	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Cardboard Box	cardboard box	15	1	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Bag	paper bag	15	1	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Birthday Card	birthday card	15	1	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Greeting Card	greeting card	15	1	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Magazine	magazine	15	1	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Flyer	flyer	15	1	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Poster	poster	15	1	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Calendar	calendar	15	1	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Plate	paper plate	15	1	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Cup	paper cup	30	2	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Towel	paper towel	30	2	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Tissue Paper	tissue paper	30	2	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Wrapping Paper	wrapping paper	30	2	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Wallpaper	wallpaper	30	2	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Coffee Filter	coffee filter	30	2	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Filter Paper	filter paper	30	2	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Napkin	paper napkin	30	2	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Straw	paper straw	30	2	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Lantern	paper lantern	30	2	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Fan Blade	paper fan blade	60	3	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Bible Cover	paper bible cover	60	3	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Pulp Mold	paper pulp mold	60	3	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Papier-Mache Mask	papier mache mask	60	3	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Papier-Mache Bowl	papier mache bowl	60	3	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Mache Vase	paper mache vase	60	3	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Lantern Shade	paper lantern shade	60	3	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Seed Pot	paper seed pot	60	3	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Address Label	paper address label	60	3	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Tag	paper tag	60	3	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Theater	paper theater	85	4	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Diorama	paper diorama	85	4	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Model	paper model	85	4	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Prototype	paper prototype	85	4	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Mockup	paper mockup	85	4	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Template	paper template	85	4	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Stencil	paper stencil	85	4	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Cutout	paper cutout	85	4	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Silhouette	paper silhouette	85	4	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Collage	paper collage	85	4	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Effigy	paper effigy	100	5	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Paper Maquette	paper maquette	100	5	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Pattern Tissue	pattern tissue	100	5	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
1am5rjzscgmb	Glassine Envelope	glassine envelope	100	5	1	0	t	2026-12-02 20:25:45.778	2026-12-02 20:25:45.817
r73jzx1068vu	Tokyo	tokyo	10	0	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
jxf9k2emjqaq	Naginata	naginata	85	4	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Glaive	glaive	85	4	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Poleaxe	poleaxe	85	4	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Kunai	kunai	85	4	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Chakram	chakram	85	4	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Atlatl	atlatl	85	4	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Falchion	falchion	85	4	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Gladius	gladius	85	4	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Wakizashi	wakizashi	85	4	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Shillelagh	shillelagh	100	5	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
19u6jh7wfej2	Italian Sausage	italian sausage	10	0	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Chorizo	chorizo	10	0	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Breakfast Sausage	breakfast sausage	10	0	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Hot Dog	hot dog	10	0	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Fresh Pork Sausage	fresh pork sausage	10	0	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Knackwurst	knackwurst	15	1	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Andouille	andouille	15	1	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Boudin Blanc	boudin blanc	15	1	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Linguiça	linguica	15	1	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Kielbasa	kielbasa	15	1	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Mettwurst	mettwurst	15	1	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Weisswurst	weisswurst	15	1	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Cumberland Sausage	cumberland sausage	15	1	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Pork Link	pork link	15	1	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Cotechino	cotechino	30	2	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Mortadella	mortadella	30	2	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Salami	salami	30	2	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Pepperoni	pepperoni	30	2	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Soppressata	soppressata	30	2	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
jxf9k2emjqaq	Kpinga	kpinga	100	5	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
19u6jh7wfej2	Bierwurst	bierwurst	30	2	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Bockwurst	bockwurst	30	2	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Thuringer	thuringer	30	2	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Saucisson Sec	saucisson sec	30	2	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Landjaeger	landjaeger	30	2	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Lomo Embuchado	lomo embuchado	60	3	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Basturma Sausage	basturma sausage	60	3	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Morisqueta Sausage	morisqueta sausage	60	3	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
r73jzx1068vu	Beijing	beijing	10	0	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Seoul	seoul	10	0	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	New Delhi	new delhi	10	0	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Bangkok	bangkok	10	0	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Damascus	damascus	10	0	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Singapore	singapore	15	1	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Kuala Lumpur	kuala lumpur	15	1	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Jakarta	jakarta	15	1	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Manila	manila	15	1	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Hanoi	hanoi	15	1	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Taipei	taipei	15	1	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Riyadh	riyadh	15	1	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Tehran	tehran	15	1	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Islamabad	islamabad	15	1	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Ankara	ankara	15	1	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Ulaanbaatar	ulaanbaatar	30	2	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Dhaka	dhaka	30	2	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Abu Dhabi	abu dhabi	30	2	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Astana	astana	30	2	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Baku	baku	30	2	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Tbilisi	tbilisi	30	2	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Yerevan	yerevan	30	2	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Kathmandu	kathmandu	30	2	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Colombo	colombo	30	2	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Vientiane	vientiane	30	2	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Bandar Seri Begawan	bandar seri begawan	60	3	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Nicosia	nicosia	60	3	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Aşgabat	asgabat	60	3	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Rangoon	rangoon	60	3	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Lhasa	lhasa	60	3	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Dili	dili	60	3	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Sri Jayawardenepura Kotte	sri jayawardenepura kotte	60	3	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Hong Kong	hong kong	60	3	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Manama	manama	85	4	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Dacca	dacca	85	4	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Georgetown	georgetown	85	4	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Macau	macau	85	4	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
19u6jh7wfej2	Sausage Roll Filling	sausage roll filling	60	3	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Krakowska	krakowska	60	3	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Kabanos	kabanos	60	3	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Kransky	kransky	60	3	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Devon	devon	60	3	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Strasbourg Sausage	strasbourg sausage	60	3	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Jambon Persille Sausage	jambon persille sausage	60	3	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Morcella	morcella	85	4	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Morcela	morcela	85	4	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Bavarian Liver Sausage	bavarian liver sausage	85	4	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Pfälzer Leberwurst	pfalzer leberwurst	85	4	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Grovkorv	grovkorv	85	4	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Fegato Sausage	fegato sausage	85	4	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Finocchiona	finocchiona	85	4	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Guanciale Sausage	guanciale sausage	85	4	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Pork And Fennel Sausage	pork and fennel sausage	85	4	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Pork And Apple Sausage	pork and apple sausage	85	4	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Bregenwurst	bregenwurst	100	5	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Pinkel	pinkel	100	5	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Knipp	knipp	100	5	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Ciauscolo	ciauscolo	100	5	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Morcón	morcon	100	5	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Saucisson Brioché	saucisson brioche	100	5	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Saucisson de Lyon	saucisson de lyon	100	5	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
19u6jh7wfej2	Saucisse Au Marc	saucisse au marc	100	5	1	0	t	2026-12-02 20:26:58.223	2026-12-02 20:26:58.364
jxf9k2emjqaq	Mambele	mambele	100	5	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Francisca	francisca	100	5	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Misericorde	misericorde	100	5	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Patu	patu	100	5	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Nulla Nulla	nulla nulla	100	5	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
1ee3e516ba34	Bucket	bucket	10	0	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Paint Bucket	paint bucket	10	0	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
r73jzx1068vu	Kota Kinabalu	kota kinabalu	85	4	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Aden	aden	85	4	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Almaty	almaty	85	4	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Ramallah	ramallah	85	4	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Erbil	erbil	100	5	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Kandy	kandy	100	5	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Nusantara	nusantara	100	5	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
r73jzx1068vu	Putrajaya	putrajaya	100	5	1	0	t	2026-12-02 20:25:46.712	2026-12-02 20:25:46.765
1ee3e516ba34	Bowl	bowl	10	0	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Paper Towel	paper towel	10	0	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Towel	towel	10	0	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Beach Towel	beach towel	10	0	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Rag	rag	10	0	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Rug	rug	10	0	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Tarp	tarp	10	0	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Cooking Pot	cooking pot	10	0	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Cleaning Bucket	cleaning bucket	15	1	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Wash Bucket	wash bucket	15	1	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Ice Bucket	ice bucket	15	1	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Plastic Bowl	plastic bowl	15	1	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Soup Bowl	soup bowl	15	1	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Cereal Bowl	cereal bowl	15	1	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Food Storage Container	food storage container	15	1	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Container	container	15	1	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Tray	tray	15	1	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Bath Towel	bath towel	15	1	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Mop Bucket	mop bucket	30	2	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Sand Bucket	sand bucket	30	2	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Mixing Bowl	mixing bowl	30	2	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Metal Bowl	metal bowl	30	2	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Ceramic Bowl	ceramic bowl	30	2	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Glass Bowl	glass bowl	30	2	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Serving Bowl	serving bowl	30	2	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Rice Bowl	rice bowl	30	2	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Dog Bowl	dog bowl	30	2	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Washing-Up Bowl	washing up bowl	30	2	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Beach Bucket	beach bucket	60	3	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Feed Bucket	feed bucket	60	3	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Salad Bowl	salad bowl	60	3	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Washbowl	washbowl	60	3	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Pet Bowl	pet bowl	60	3	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Cat Bowl	cat bowl	60	3	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Wash Tub	wash tub	60	3	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Washbasin	washbasin	60	3	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Enamel Basin	enamel basin	60	3	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Hospital Wash Basin	hospital wash basin	60	3	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
34r8yt2arp32	Brazil	brazil	10	0	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Germany	germany	10	0	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Argentina	argentina	10	0	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	France	france	10	0	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Italy	italy	10	0	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Spain	spain	10	0	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	England	england	10	0	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Lionel Messi	lionel messi	10	0	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Pelé	pele	10	0	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Diego Maradona	diego maradona	10	0	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Uruguay	uruguay	15	1	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	United States	united states	15	1	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Kylian Mbappé	kylian mbappe	15	1	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Zinedine Zidane	zinedine zidane	15	1	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Ronaldo Nazário	ronaldo nazario	15	1	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Ronaldinho	ronaldinho	15	1	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Megan Rapinoe	megan rapinoe	15	1	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Alex Morgan	alex morgan	15	1	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Mia Hamm	mia hamm	15	1	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Bobby Moore	bobby moore	15	1	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
1ee3e516ba34	Livestock Water Bucket	livestock water bucket	85	4	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Coffee Tin	coffee tin	85	4	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Air Handler Drain Pan	air handler drain pan	85	4	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Boiler Drip Tray	boiler drip tray	85	4	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Spill Containment Berm	spill containment berm	85	4	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Spill Deck	spill deck	85	4	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Secondary Containment Bin	secondary containment bin	85	4	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Utility Rug	utility rug	85	4	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Waterhog Mat	waterhog mat	85	4	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Pipe Leak Diverter	pipe leak diverter	85	4	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Emesis Basin	emesis basin	100	5	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Bus Tub	bus tub	100	5	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
34r8yt2arp32	Kaká	kaka	30	2	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Cafu	cafu	30	2	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Roberto Carlos	roberto carlos	30	2	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Rivaldo	rivaldo	30	2	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Romário	romario	30	2	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Xavi	xavi	30	2	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Iker Casillas	iker casillas	30	2	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Sergio Ramos	sergio ramos	30	2	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Carles Puyol	carles puyol	30	2	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Fernando Torres	fernando torres	30	2	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Alessandro Del Piero	alessandro del piero	60	3	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Julián Álvarez	julian alvarez	60	3	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Dino Zoff	dino zoff	60	3	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Norway	norway	60	3	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Japan	japan	60	3	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Sergio Busquets	sergio busquets	60	3	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Xabi Alonso	xabi alonso	60	3	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Cesc Fàbregas	cesc fabregas	60	3	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	David Silva	david silva	60	3	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Raphaël Varane	raphael varane	60	3	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Jairzinho	jairzinho	85	4	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Nobby Stiles	nobby stiles	85	4	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Jack Charlton	jack charlton	85	4	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Homare Sawa	homare sawa	85	4	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Birgit Prinz	birgit prinz	85	4	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Rose Lavelle	rose lavelle	85	4	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Emmanuel Petit	emmanuel petit	85	4	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Laurent Blanc	laurent blanc	85	4	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	David Trezeguet	david trezeguet	85	4	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Youri Djorkaeff	youri djorkaeff	85	4	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Tostão	tostao	100	5	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Sepp Maier	sepp maier	100	5	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Jorge Burruchaga	jorge burruchaga	100	5	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	José Nasazzi	jose nasazzi	100	5	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Obdulio Varela	obdulio varela	100	5	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Silvio Piola	silvio piola	100	5	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Gérson	gerson	100	5	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
34r8yt2arp32	Héctor Castro	hector castro	100	5	1	0	t	2026-12-02 20:26:59.197	2026-12-02 20:26:59.276
1ee3e516ba34	Bunded Pallet	bunded pallet	100	5	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Spill Sock	spill sock	100	5	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
1ee3e516ba34	Absorbent Boom	absorbent boom	100	5	1	0	t	2026-12-02 20:28:11.369	2026-12-02 20:28:11.433
jxf9k2emjqaq	Xiphos	xiphos	100	5	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Shotel	shotel	100	5	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
jxf9k2emjqaq	Bagh Nakh	bagh nakh	100	5	1	0	t	2026-12-02 20:29:24.143	2026-12-02 20:29:24.236
11b9maeazi1i	Hearts	hearts	15	1	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Spades	spades	15	1	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Go Fish	go fish	15	1	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
35cykg4oy52f	Mickey Mouse	mickey mouse	10	0	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Minnie Mouse	minnie mouse	10	0	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Jerry	jerry	10	0	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Remy	remy	15	1	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Stuart Little	stuart little	15	1	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Speedy Gonzales	speedy gonzales	30	2	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Splinter	splinter	30	2	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Mighty Mouse	mighty mouse	30	2	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Fievel Mousekewitz	fievel mousekewitz	30	2	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Templeton	templeton	30	2	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Scabbers	scabbers	30	2	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Despereaux	despereaux	30	2	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Danger Mouse	danger mouse	30	2	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Gus	gus	30	2	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Mr. Jingles	mr jingles	30	2	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
11b9maeazi1i	War	war	15	1	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Crazy Eights	crazy eights	15	1	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Euchre	euchre	15	1	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Canasta	canasta	15	1	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Gin Rummy	gin rummy	15	1	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Pinochle	pinochle	15	1	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Cribbage	cribbage	15	1	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Whist	whist	30	2	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Klondike	klondike	30	2	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Spider Solitaire	spider solitaire	30	2	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	FreeCell	freecell	30	2	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Scopa	scopa	30	2	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Baccarat	baccarat	30	2	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Uno	uno	30	2	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Old Maid	old maid	30	2	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Kemps	kemps	30	2	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
35cykg4oy52f	The Brain	the brain	60	3	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Bernard and Bianca	bernard and bianca	60	3	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Mrs. Frisby	mrs frisby	60	3	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Nicodemus	nicodemus	60	3	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Basil of Baker Street	basil of baker street	85	4	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Rizzo the Rat	rizzo the rat	85	4	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Angelina Ballerina	angelina ballerina	85	4	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Reepicheep	reepicheep	100	5	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
35cykg4oy52f	Professor Ratigan	professor ratigan	100	5	1	0	t	2026-12-02 20:27:00.086	2026-12-02 20:27:00.14
1fvnuq69w4jc	Calories	calories	10	0	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Total Fat	total fat	10	0	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Protein	protein	10	0	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Saturated Fat	saturated fat	15	1	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Cholesterol	cholesterol	15	1	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Sodium	sodium	15	1	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Total Carbohydrate	total carbohydrate	15	1	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Dietary Fiber	dietary fiber	15	1	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Total Sugars	total sugars	15	1	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Serving Size	serving size	15	1	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Trans Fat	trans fat	30	2	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Added Sugars	added sugars	30	2	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Calcium	calcium	30	2	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Iron	iron	30	2	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Servings Per Container	servings per container	30	2	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Percent Daily Value	percent daily value	30	2	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Vitamin D	vitamin d	60	3	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Potassium	potassium	60	3	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Vitamin A	vitamin a	60	3	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Vitamin C	vitamin c	60	3	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Calories From Fat	calories from fat	60	3	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Sugar Alcohol	sugar alcohol	60	3	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Polyunsaturated Fat	polyunsaturated fat	100	5	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
1fvnuq69w4jc	Monounsaturated Fat	monounsaturated fat	100	5	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
b11eaec2965a	Mold	mold	10	0	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Broken Window	broken window	10	0	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Drafts	drafts	10	0	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Peeling Paint	peeling paint	10	0	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Clogged Gutter	clogged gutter	10	0	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Leaking Tap	leaking tap	10	0	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Clogged Toilet	clogged toilet	10	0	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Clogged Sink	clogged sink	10	0	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Window Condensation	window condensation	10	0	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Loose Doorknob	loose doorknob	10	0	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Roof Leak	roof leak	15	1	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Burst Pipe	burst pipe	15	1	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Termites	termites	15	1	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Water Damage	water damage	15	1	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Power Outage	power outage	15	1	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Clogged Drain	clogged drain	15	1	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Cracked Wall	cracked wall	15	1	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Damp	damp	15	1	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Roof Damage	roof damage	15	1	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
1fvnuq69w4jc	Soluble Fiber	soluble fiber	100	5	1	0	t	2026-12-02 20:28:12.346	2026-12-02 20:28:12.396
11b9maeazi1i	Mao	mao	30	2	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Sevens	sevens	60	3	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Thirty-One	thirty one	60	3	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Nertz	nertz	60	3	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Pyramid	pyramid	60	3	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Yukon	yukon	60	3	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Scat	scat	60	3	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Shanghai Rummy	shanghai rummy	60	3	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Hand and Foot	hand and foot	60	3	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Meld	meld	60	3	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Knock Rummy	knock rummy	60	3	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Schwarzer Peter	schwarzer peter	85	4	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Borax	borax	85	4	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Bomba	bomba	85	4	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
3lri5jkjk7k1	Lionel Messi	lionel messi	10	0	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Cristiano Ronaldo	cristiano ronaldo	10	0	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Pelé	pele	10	0	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Diego Maradona	diego maradona	10	0	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
11b9maeazi1i	Brisca	brisca	85	4	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Bura	bura	85	4	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Bazar	bazar	85	4	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Basset	basset	85	4	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Bela	bela	85	4	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Bebop	bebop	85	4	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
b11eaec2965a	Missing Roof Shingles	missing roof shingles	15	1	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	No Heating	no heating	30	2	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Bad Wiring	bad wiring	30	2	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Loose Roof Tile	loose roof tile	30	2	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Missing Roof Tile	missing roof tile	30	2	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Cracked Roof Tile	cracked roof tile	30	2	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Curling Shingles	curling shingles	30	2	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Sagging Roof	sagging roof	30	2	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Roof Rot	roof rot	30	2	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Attic Leak	attic leak	30	2	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Roof Flashing Leak	roof flashing leak	30	2	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Shingle Granule Loss	shingle granule loss	60	3	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Shingle Blistering	shingle blistering	60	3	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Roof Deck Damage	roof deck damage	60	3	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Roof Sheathing Rot	roof sheathing rot	60	3	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Loose Flashing	loose flashing	60	3	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Chimney Flashing Leak	chimney flashing leak	60	3	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Mortar Failure	mortar failure	60	3	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Leaning Chimney	leaning chimney	60	3	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Brick Spalling	brick spalling	60	3	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Blocked Flue	blocked flue	60	3	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Chimney Liner Damage	chimney liner damage	100	5	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Copper Pipe Pinhole	copper pipe pinhole	100	5	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Efflorescence	efflorescence	100	5	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Attic Frost	attic frost	100	5	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Powderpost Beetles	powderpost beetles	100	5	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Tape Joint Crack	tape joint crack	100	5	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
b11eaec2965a	Nail Pops	nail pops	100	5	1	0	t	2026-12-02 20:27:01.109	2026-12-02 20:27:01.173
11b9maeazi1i	Berg	berg	85	4	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Kabu	kabu	100	5	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Lanterloo	lanterloo	100	5	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Lora	lora	100	5	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Moulin	moulin	100	5	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Nosey	nosey	100	5	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Paskahousu	paskahousu	100	5	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Tablanette	tablanette	100	5	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Vira	vira	100	5	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
11b9maeazi1i	Whiskey Poker	whiskey poker	100	5	1	0	t	2026-12-02 20:31:51.929	2026-12-02 20:31:51.968
2h1jbrlmxcsz	Frankenstein's Monster	frankensteins monster	10	0	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Dracula	dracula	10	0	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Godzilla	godzilla	10	0	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Bigfoot	bigfoot	10	0	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Loch Ness Monster	loch ness monster	10	0	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Vampire	vampire	10	0	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Werewolf	werewolf	10	0	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Zombie	zombie	10	0	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	King Kong	king kong	10	0	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Cookie Monster	cookie monster	10	0	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Mummy	mummy	15	1	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Yeti	yeti	15	1	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Kraken	kraken	15	1	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Dragon	dragon	15	1	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Sulley	sulley	15	1	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Mike Wazowski	mike wazowski	15	1	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Medusa	medusa	15	1	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Cyclops	cyclops	15	1	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Ogre	ogre	15	1	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Troll	troll	15	1	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
3lri5jkjk7k1	David Beckham	david beckham	10	0	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Kylian Mbappé	kylian mbappe	10	0	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Neymar	neymar	10	0	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Erling Haaland	erling haaland	10	0	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
2h1jbrlmxcsz	Hydra	hydra	30	2	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Goblin	goblin	30	2	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Ghoul	ghoul	30	2	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
3lri5jkjk7k1	Wayne Rooney	wayne rooney	10	0	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Harry Kane	harry kane	10	0	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Zinedine Zidane	zinedine zidane	15	1	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Ronaldinho	ronaldinho	15	1	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Ronaldo Nazário	ronaldo nazario	15	1	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Thierry Henry	thierry henry	15	1	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Steven Gerrard	steven gerrard	15	1	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Frank Lampard	frank lampard	15	1	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Jude Bellingham	jude bellingham	15	1	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Kevin De Bruyne	kevin de bruyne	15	1	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Lamine Yamal	lamine yamal	15	1	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Bukayo Saka	bukayo saka	15	1	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Sergio Ramos	sergio ramos	30	2	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Paul Pogba	paul pogba	30	2	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Kaká	kaka	30	2	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Andrés Iniesta	andres iniesta	30	2	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Xavi	xavi	30	2	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Karim Benzema	karim benzema	30	2	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Luis Suárez	luis suarez	30	2	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Gareth Bale	gareth bale	30	2	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Marcus Rashford	marcus rashford	30	2	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Phil Foden	phil foden	30	2	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Franz Beckenbauer	franz beckenbauer	60	3	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Jamie Vardy	jamie vardy	60	3	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Peter Crouch	peter crouch	60	3	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Jack Grealish	jack grealish	60	3	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Jordan Pickford	jordan pickford	60	3	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Harry Maguire	harry maguire	60	3	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Cesc Fàbregas	cesc fabregas	60	3	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Fernando Torres	fernando torres	60	3	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Sergio Agüero	sergio aguero	60	3	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	David Silva	david silva	60	3	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Ruud van Nistelrooy	ruud van nistelrooy	85	4	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Ruud Gullit	ruud gullit	85	4	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Marco van Basten	marco van basten	85	4	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Fabio Cannavaro	fabio cannavaro	85	4	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Andriy Shevchenko	andriy shevchenko	85	4	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Eusébio	eusebio	85	4	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Thibaut Courtois	thibaut courtois	85	4	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Yaya Touré	yaya toure	85	4	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	George Weah	george weah	85	4	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Jay-Jay Okocha	jay jay okocha	85	4	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Lev Yashin	lev yashin	100	5	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Pavel Nedvěd	pavel nedved	100	5	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Gheorghe Hagi	gheorghe hagi	100	5	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Hristo Stoichkov	hristo stoichkov	100	5	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Davor Šuker	davor suker	100	5	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Michael Laudrup	michael laudrup	100	5	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Just Fontaine	just fontaine	100	5	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Raymond Kopa	raymond kopa	100	5	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Dixie Dean	dixie dean	100	5	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
3lri5jkjk7k1	Tom Finney	tom finney	100	5	1	0	t	2026-12-02 20:28:13.342	2026-12-02 20:28:13.419
2h1jbrlmxcsz	Gremlin	gremlin	30	2	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Cthulhu	cthulhu	30	2	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Pennywise	pennywise	30	2	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Predator	predator	30	2	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	The Blob	the blob	30	2	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Creature from the Black Lagoon	creature from the black lagoon	30	2	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	The Wolf Man	the wolf man	30	2	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Manticore	manticore	60	3	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Behemoth	behemoth	60	3	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Rodan	rodan	60	3	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	King Ghidorah	king ghidorah	60	3	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Mechagodzilla	mechagodzilla	60	3	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Gamera	gamera	60	3	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Graboid	graboid	60	3	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Rancor	rancor	60	3	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Sarlacc	sarlacc	60	3	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Wampa	wampa	60	3	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Tengu	tengu	85	4	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Nidhogg	nidhogg	85	4	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Echidna	echidna	85	4	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Tarasque	tarasque	85	4	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Beast of Gévaudan	beast of gevaudan	85	4	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Mokele-mbembe	mokele mbembe	85	4	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Champ	champ	85	4	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Flatwoods Monster	flatwoods monster	85	4	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Dover Demon	dover demon	85	4	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Displacer Beast	displacer beast	85	4	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Penanggalan	penanggalan	100	5	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Jorogumo	jorogumo	100	5	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Taotie	taotie	100	5	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Squonk	squonk	100	5	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Snallygaster	snallygaster	100	5	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Hidebehind	hidebehind	100	5	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Fresno Nightcrawler	fresno nightcrawler	100	5	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
7f11d1d0d2a4	Gloves	gloves	10	0	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Rubber Gloves	rubber gloves	10	0	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Soccer Cleats	soccer cleats	10	0	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Pliers	pliers	10	0	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Chopsticks	chopsticks	10	0	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Work Gloves	work gloves	15	1	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Gardening Gloves	gardening gloves	15	1	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Weightlifting Gloves	weightlifting gloves	15	1	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Goalkeeper Gloves	goalkeeper gloves	15	1	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Climbing Chalk	climbing chalk	15	1	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Chalk	chalk	15	1	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Grip Tape	grip tape	15	1	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Studded Boots	studded boots	15	1	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Cleats	cleats	15	1	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Track Spikes	track spikes	15	1	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Dishwashing Gloves	dishwashing gloves	30	2	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Cut-Resistant Gloves	cut resistant gloves	30	2	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Mechanic Gloves	mechanic gloves	30	2	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Climbing Gloves	climbing gloves	30	2	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Gym Gloves	gym gloves	30	2	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Training Gloves	training gloves	30	2	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Receiver Gloves	receiver gloves	30	2	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Batting Gloves	batting gloves	30	2	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Golf Glove	golf glove	30	2	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Cycling Gloves	cycling gloves	30	2	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Belay Gloves	belay gloves	60	3	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Wakeboarding Gloves	wakeboarding gloves	60	3	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Pull-Up Gloves	pull up gloves	60	3	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Calisthenics Grips	calisthenics grips	60	3	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Palm Grips	palm grips	60	3	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Lifting Hooks	lifting hooks	60	3	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Figure-Eight Lifting Straps	figure eight lifting straps	60	3	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Lifting Strap	lifting strap	60	3	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Dumbbell Grip Pad	dumbbell grip pad	60	3	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Barbell Grip	barbell grip	60	3	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Motorcycle Grip	motorcycle grip	85	4	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Scooter Grip	scooter grip	85	4	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Stomp Pad	stomp pad	85	4	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Snow Socks	snow socks	85	4	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Sand Ladders	sand ladders	85	4	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Non-Slip Grit Additive	non slip grit additive	85	4	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Soft Vise Jaws	soft vise jaws	85	4	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Rubber Jaw Pads	rubber jaw pads	85	4	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
2h1jbrlmxcsz	Popobawa	popobawa	100	5	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Ahuizotl	ahuizotl	100	5	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
2h1jbrlmxcsz	Camazotz	camazotz	100	5	1	0	t	2026-12-02 20:29:24.962	2026-12-02 20:29:25.051
7f11d1d0d2a4	Guitar Pick Grip Sticker	guitar pick grip sticker	85	4	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Rope Grip	rope grip	85	4	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Dragon Boat Gloves	dragon boat gloves	100	5	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Pine Tar Rag	pine tar rag	100	5	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Ballet Shoe Grip Pad	ballet shoe grip pad	100	5	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Skimboard Wax	skimboard wax	100	5	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Recovery Traction Board	recovery traction board	100	5	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Page Turner Finger Cap	page turner finger cap	100	5	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Fingertip Moistener	fingertip moistener	100	5	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
7f11d1d0d2a4	Crutch Handle Pad	crutch handle pad	100	5	1	0	t	2026-12-02 20:28:14.234	2026-12-02 20:28:14.298
2zt1mhz9utlk	India	india	10	0	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Pakistan	pakistan	10	0	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Ireland	ireland	10	0	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Israel	israel	10	0	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Nigeria	nigeria	10	0	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Kenya	kenya	10	0	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Jamaica	jamaica	10	0	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Philippines	philippines	10	0	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Ukraine	ukraine	10	0	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Poland	poland	15	1	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Finland	finland	15	1	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Ghana	ghana	15	1	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Bangladesh	bangladesh	15	1	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Algeria	algeria	15	1	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Vietnam	vietnam	15	1	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Indonesia	indonesia	15	1	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Egypt	egypt	15	1	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Zimbabwe	zimbabwe	15	1	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	South Korea	south korea	15	1	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Sri Lanka	sri lanka	30	2	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Myanmar	myanmar	30	2	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Uganda	uganda	30	2	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Tanzania	tanzania	30	2	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Zambia	zambia	30	2	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Botswana	botswana	30	2	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
3lvrub6d6x5p	Anne Hathaway	anne hathaway	10	0	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Kendrick	anna kendrick	10	0	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anne Frank	anne frank	10	0	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Princess Anne	princess anne	10	0	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anne Boleyn	anne boleyn	10	0	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Faris	anna faris	10	0	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Wintour	anna wintour	10	0	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Nicole Smith	anna nicole smith	15	1	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
2zt1mhz9utlk	Namibia	namibia	30	2	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Angola	angola	30	2	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Mozambique	mozambique	30	2	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Morocco	morocco	30	2	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	North Macedonia	north macedonia	60	3	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Moldova	moldova	60	3	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Albania	albania	60	3	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Panama	panama	60	3	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Bulgaria	bulgaria	60	3	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Mongolia	mongolia	60	3	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Afghanistan	afghanistan	60	3	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
20ffce71vrnr	Kazakh	kazakh	85	4	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
3lvrub6d6x5p	Anna Kournikova	anna kournikova	15	1	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Queen Anne	queen anne	15	1	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Paquin	anna paquin	15	1	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anne Heche	anne heche	15	1	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Delvey	anna delvey	15	1	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anne of Cleves	anne of cleves	15	1	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anne Robinson	anne robinson	15	1	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Friel	anna friel	15	1	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anne Rice	anne rice	15	1	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anne Bancroft	anne bancroft	30	2	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anne Murray	anne murray	30	2	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Chlumsky	anna chlumsky	30	2	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Camp	anna camp	30	2	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Maxwell Martin	anna maxwell martin	30	2	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Popplewell	anna popplewell	30	2	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Torv	anna torv	30	2	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Gunn	anna gunn	30	2	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Sawai	anna sawai	30	2	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Cathcart	anna cathcart	30	2	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Diop	anna diop	60	3	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Massey	anna massey	60	3	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Neagle	anna neagle	60	3	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Deavere Smith	anna deavere smith	60	3	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Konkle	anna konkle	60	3	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Baryshnikov	anna baryshnikov	60	3	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Madeley	anna madeley	60	3	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Calvi	anna calvi	60	3	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Nalick	anna nalick	60	3	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Quindlen	anna quindlen	60	3	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Leonowens	anna leonowens	85	4	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Wilson-Jones	anna wilson jones	85	4	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Vissi	anna vissi	85	4	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Tatangelo	anna tatangelo	85	4	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Oxa	anna oxa	85	4	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna German	anna german	85	4	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Atkins	anna atkins	85	4	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Ewers	anna ewers	85	4	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Kiesenhofer	anna kiesenhofer	85	4	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna van der Breggen	anna van der breggen	85	4	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anne Conway	anne conway	100	5	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anne Finch	anne finch	100	5	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anne Killigrew	anne killigrew	100	5	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anne Truitt	anne truitt	100	5	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anne Desclos	anne desclos	100	5	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Seghers	anna seghers	100	5	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Kavan	anna kavan	100	5	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Laetitia Barbauld	anna laetitia barbauld	100	5	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anna Seward	anna seward	100	5	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
3lvrub6d6x5p	Anne Haug	anne haug	100	5	1	0	t	2026-12-02 20:28:15.262	2026-12-02 20:28:15.352
2zt1mhz9utlk	Hungary	hungary	60	3	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Malawi	malawi	60	3	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Gambia	gambia	60	3	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Central African Republic	central african republic	85	4	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Saint Lucia	saint lucia	85	4	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Guinea-Bissau	guinea bissau	100	5	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Cape Verde	cape verde	100	5	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
2zt1mhz9utlk	Antigua and Barbuda	antigua and barbuda	100	5	1	0	t	2026-12-02 20:29:25.958	2026-12-02 20:29:26.02
20ffce71vrnr	American	american	10	0	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	British	british	10	0	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	French	french	10	0	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	German	german	10	0	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Italian	italian	10	0	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Spanish	spanish	10	0	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Chinese	chinese	10	0	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Japanese	japanese	10	0	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Mexican	mexican	10	0	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Canadian	canadian	10	0	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Irish	irish	15	1	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Australian	australian	15	1	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	English	english	15	1	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Scottish	scottish	15	1	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Russian	russian	15	1	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Indian	indian	15	1	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Brazilian	brazilian	15	1	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Greek	greek	15	1	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Dutch	dutch	15	1	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Swedish	swedish	15	1	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
dj68m81v6eop	Smirnoff	smirnoff	10	0	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Jack Daniels	jack daniels	10	0	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Bacardi	bacardi	10	0	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Jose Cuervo	jose cuervo	10	0	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Hennessy	hennessy	10	0	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Grey Goose	grey goose	15	1	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Captain Morgan	captain morgan	15	1	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Absolut	absolut	15	1	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Jameson	jameson	15	1	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Baileys	baileys	15	1	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Jim Beam	jim beam	15	1	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Tanqueray	tanqueray	15	1	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Crown Royal	crown royal	15	1	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Patron	patron	15	1	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Fireball	fireball	15	1	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Johnnie Walker	johnnie walker	30	2	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Glenfiddich	glenfiddich	30	2	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Chivas Regal	chivas regal	30	2	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Maker's Mark	makers mark	30	2	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Ardbeg	ardbeg	30	2	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Macallan	macallan	30	2	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Don Julio	don julio	30	2	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Seagram's	seagrams	30	2	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Kahlua	kahlua	30	2	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Malibu	malibu	30	2	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Whitley Neill	whitley neill	60	3	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	The Glenlivet	the glenlivet	60	3	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Oban	oban	60	3	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Talisker	talisker	60	3	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Laphroaig	laphroaig	60	3	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Lagavulin	lagavulin	60	3	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Balvenie	balvenie	60	3	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Booker's	bookers	60	3	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Knob Creek	knob creek	60	3	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Sazerac	sazerac	60	3	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Malfy	malfy	85	4	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Roku	roku	85	4	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Ki No Bi	ki no bi	85	4	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Sipsmith	sipsmith	85	4	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Nolet's	nolets	85	4	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Aviation	aviation	85	4	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Leopold Bros	leopold bros	85	4	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	New Riff	new riff	85	4	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Stagg	stagg	85	4	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Eagle Rare	eagle rare	85	4	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Destileria Limtuaco	destileria limtuaco	100	5	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Hogar	hogar	100	5	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Rutte	rutte	100	5	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Filliers	filliers	100	5	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Oude Meester	oude meester	100	5	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Cruz Blanco	cruz blanco	100	5	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Los Arango	los arango	100	5	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Iguana	iguana	100	5	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
dj68m81v6eop	Pitu	pitu	100	5	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
20ffce71vrnr	Norwegian	norwegian	30	2	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Danish	danish	30	2	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Finnish	finnish	30	2	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Belgian	belgian	30	2	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Austrian	austrian	30	2	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Turkish	turkish	30	2	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Egyptian	egyptian	30	2	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Argentine	argentine	30	2	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Colombian	colombian	30	2	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Cuban	cuban	30	2	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Slovak	slovak	60	3	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Slovenian	slovenian	60	3	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Lithuanian	lithuanian	60	3	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Latvian	latvian	60	3	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Estonian	estonian	60	3	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Albanian	albanian	60	3	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Bosnian	bosnian	60	3	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Belarusian	belarusian	60	3	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Georgian	georgian	60	3	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Armenian	armenian	60	3	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Paraguayan	paraguayan	85	4	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Honduran	honduran	85	4	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Salvadoran	salvadoran	85	4	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Nicaraguan	nicaraguan	85	4	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Burmese	burmese	85	4	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
dj68m81v6eop	Velho Barreiro	velho barreiro	100	5	1	0	t	2026-12-02 20:28:16.21	2026-12-02 20:28:16.28
1awijnj1kyn0	Straw	straw	10	0	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Pipe	pipe	10	0	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Tube	tube	10	0	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Bottle	bottle	10	0	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Cup	cup	10	0	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Glass Bottle	glass bottle	10	0	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Can	can	15	1	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Mug	mug	15	1	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Vase	vase	15	1	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Bucket	bucket	15	1	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Barrel	barrel	15	1	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Drum	drum	15	1	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Jar	jar	15	1	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Balloon	balloon	15	1	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Thermos	thermos	15	1	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Mailbox	mailbox	15	1	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Tunnel	tunnel	30	2	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Cave	cave	30	2	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Canister	canister	30	2	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Flute	flute	30	2	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Clarinet	clarinet	30	2	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Trumpet	trumpet	30	2	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Trombone	trombone	30	2	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Recorder	recorder	30	2	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Ocarina	ocarina	30	2	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Pringles Can	pringles can	30	2	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Rolling Pin	rolling pin	60	3	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Lighthouse	lighthouse	60	3	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Column	column	60	3	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Chimney	chimney	60	3	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Well	well	60	3	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Pipe Cleaner	pipe cleaner	60	3	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Golf Club	golf club	60	3	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Pool Cue	pool cue	60	3	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Fishing Rod	fishing rod	60	3	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Walking Stick	walking stick	60	3	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Fiberglass Tube	fiberglass tube	85	4	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	PVC Pipe	pvc pipe	85	4	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Copper Pipe	copper pipe	85	4	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Lead Pipe	lead pipe	85	4	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Tin Whistle	tin whistle	85	4	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Tin Whistle Body	tin whistle body	85	4	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Shawm	shawm	85	4	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Krummhorn	krummhorn	85	4	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Serpent	serpent	85	4	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Cornet	cornet	85	4	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Fipple Flute	fipple flute	100	5	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Hollow Rivet	hollow rivet	100	5	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Hollow Needle	hollow needle	100	5	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Stent	stent	100	5	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Catheter	catheter	100	5	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Bronchoscope	bronchoscope	100	5	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Lumen	lumen	100	5	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
1awijnj1kyn0	Medullary Cavity	medullary cavity	100	5	1	0	t	2026-12-02 20:29:26.853	2026-12-02 20:29:26.917
20ffce71vrnr	Uzbek	uzbek	85	4	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Emirati	emirati	85	4	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Qatari	qatari	85	4	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Kuwaiti	kuwaiti	85	4	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Omani	omani	100	5	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Sammarinese	sammarinese	100	5	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Ni-Vanuatu	ni vanuatu	100	5	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Kittitian	kittitian	100	5	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Basotho	basotho	100	5	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Burkinabe	burkinabe	100	5	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Malagasy	malagasy	100	5	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
zs166wfhiuzw	Patrick Star	patrick star	10	0	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Robin	robin	10	0	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Barney Rubble	barney rubble	10	0	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Milhouse	milhouse	10	0	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Dwight Schrute	dwight schrute	10	0	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Jesse Pinkman	jesse pinkman	10	0	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Joey Tribbiani	joey tribbiani	10	0	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
20ffce71vrnr	Vincentian	vincentian	100	5	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Emaswati	emaswati	100	5	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
20ffce71vrnr	Beninese	beninese	100	5	1	0	t	2026-12-02 20:31:52.683	2026-12-02 20:31:52.722
zs166wfhiuzw	Watson	watson	10	0	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Chandler Bing	chandler bing	10	0	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Kramer	kramer	15	1	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	George Costanza	george costanza	15	1	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Ethel Mertz	ethel mertz	15	1	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Tonto	tonto	15	1	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Ron Stoppable	ron stoppable	15	1	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Barney Stinson	barney stinson	15	1	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Turk	turk	15	1	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Scooby-Doo	scooby doo	15	1	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Shaggy	shaggy	15	1	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Pikachu	pikachu	15	1	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Tails	tails	30	2	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Boo-Boo	boo boo	30	2	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Waylon Smithers	waylon smithers	30	2	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Butters	butters	30	2	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Kenny McCormick	kenny mccormick	30	2	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Kyle Broflovski	kyle broflovski	30	2	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Brian Griffin	brian griffin	30	2	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Ferb	ferb	30	2	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Chuckie Finster	chuckie finster	30	2	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Sokka	sokka	30	2	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Lenny Leonard	lenny leonard	60	3	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Carl Carlson	carl carlson	60	3	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Barney Gumble	barney gumble	60	3	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Todd Chavez	todd chavez	60	3	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Gerald Johanssen	gerald johanssen	60	3	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Skeeter Valentine	skeeter valentine	60	3	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Sheen Estevez	sheen estevez	60	3	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Carl Wheezer	carl wheezer	60	3	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Darwin Watterson	darwin watterson	60	3	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Penfold	penfold	60	3	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Baljeet	baljeet	85	4	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Buford	buford	85	4	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Tucker Foley	tucker foley	85	4	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Chloe Sullivan	chloe sullivan	85	4	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	John Diggle	john diggle	85	4	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Ralph Malph	ralph malph	85	4	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Lenny and Squiggy	lenny and squiggy	85	4	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	B.J. Hunnicutt	b j hunnicutt	85	4	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Six	six	85	4	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Roger Sterling	roger sterling	85	4	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Iolaus	iolaus	100	5	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Kevin Keller	kevin keller	100	5	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Tao Xu	tao xu	100	5	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
zs166wfhiuzw	Jeremy Usborne	jeremy usborne	100	5	1	0	t	2026-12-02 20:29:27.809	2026-12-02 20:29:27.872
iv6dd1bh9gay	Snake	snake	10	0	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Spider	spider	10	0	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Mushroom	mushroom	10	0	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Poison Ivy	poison ivy	10	0	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Bleach	bleach	10	0	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Rat Poison	rat poison	10	0	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Arsenic	arsenic	10	0	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Poison Dart Frog	poison dart frog	10	0	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Cyanide	cyanide	10	0	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Scorpion	scorpion	15	1	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Jellyfish	jellyfish	15	1	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Pufferfish	pufferfish	15	1	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Poison Oak	poison oak	15	1	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Hemlock	hemlock	15	1	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Lead	lead	15	1	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Mercury	mercury	15	1	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Antifreeze	antifreeze	15	1	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Carbon Monoxide	carbon monoxide	15	1	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Black Widow	black widow	15	1	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Oleander	oleander	30	2	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Nightshade	nightshade	30	2	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Foxglove	foxglove	30	2	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
fdts901xuxml	Lake Superior	lake superior	10	0	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Lake Michigan	lake michigan	10	0	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Gulf of Mexico	gulf of mexico	10	0	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Mississippi River	mississippi river	10	0	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Great Lakes	great lakes	10	0	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Hudson Bay	hudson bay	10	0	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Lake Erie	lake erie	15	1	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Lake Huron	lake huron	15	1	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Lake Ontario	lake ontario	15	1	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Great Salt Lake	great salt lake	15	1	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Chesapeake Bay	chesapeake bay	15	1	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Lake Tahoe	lake tahoe	30	2	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	San Francisco Bay	san francisco bay	30	2	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Colorado River	colorado river	30	2	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Rio Grande	rio grande	30	2	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Missouri River	missouri river	30	2	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Ohio River	ohio river	30	2	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Columbia River	columbia river	30	2	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Hudson River	hudson river	30	2	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Bay of Fundy	bay of fundy	30	2	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
iv6dd1bh9gay	Cigarettes	cigarettes	30	2	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Pesticide	pesticide	30	2	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Ammonia	ammonia	30	2	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Cleaning Products	cleaning products	30	2	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Chlorine	chlorine	30	2	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Gasoline	gasoline	30	2	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Chocolate	chocolate	30	2	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Death Cap	death cap	60	3	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Alcohol	alcohol	60	3	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Weed Killer	weed killer	60	3	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Drain Cleaner	drain cleaner	60	3	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Laundry Pods	laundry pods	60	3	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Mothballs	mothballs	60	3	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Battery Acid	battery acid	60	3	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Grapes	grapes	60	3	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Lilies	lilies	60	3	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Cherry Pits	cherry pits	60	3	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Giant Hogweed	giant hogweed	85	4	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Cone Snail	cone snail	85	4	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Polonium	polonium	85	4	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Botulinum Toxin	botulinum toxin	85	4	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Manchineel	manchineel	100	5	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
1pt3573ujfz2	Mare	mare	10	0	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
fdts901xuxml	Puget Sound	puget sound	30	2	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Great Bear Lake	great bear lake	60	3	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Great Slave Lake	great slave lake	60	3	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Gulf of St Lawrence	gulf of st lawrence	60	3	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Yukon River	yukon river	60	3	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Mackenzie River	mackenzie river	60	3	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Baffin Bay	baffin bay	60	3	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Bering Strait	bering strait	60	3	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Beaufort Sea	beaufort sea	60	3	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Gulf of Alaska	gulf of alaska	60	3	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Labrador Sea	labrador sea	60	3	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Davis Strait	davis strait	85	4	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Hudson Strait	hudson strait	85	4	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Ungava Bay	ungava bay	85	4	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Foxe Basin	foxe basin	85	4	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Amundsen Gulf	amundsen gulf	85	4	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Coronation Gulf	coronation gulf	85	4	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Lancaster Sound	lancaster sound	85	4	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Cabot Strait	cabot strait	85	4	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Northumberland Strait	northumberland strait	85	4	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Strait of Belle Isle	strait of belle isle	85	4	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Passamaquoddy Bay	passamaquoddy bay	100	5	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Lake Pátzcuaro	lake patzcuaro	100	5	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Lake Texcoco	lake texcoco	100	5	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Laguna Madre	laguna madre	100	5	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Gulf of Fonseca	gulf of fonseca	100	5	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Reindeer Lake	reindeer lake	100	5	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Lake Winnipegosis	lake winnipegosis	100	5	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Lake Mistassini	lake mistassini	100	5	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Pyramid Lake	pyramid lake	100	5	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
fdts901xuxml	Lake Sakakawea	lake sakakawea	100	5	1	0	t	2026-12-02 20:29:28.829	2026-12-02 20:29:28.9
iv6dd1bh9gay	Destroying Angel	destroying angel	100	5	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Rough-Skinned Newt	rough skinned newt	100	5	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Puss Caterpillar	puss caterpillar	100	5	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
iv6dd1bh9gay	Elderberries	elderberries	100	5	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
2o312pqvmqvn	Roman Roads	roman roads	10	0	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Aqueduct	aqueduct	10	0	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Colosseum	colosseum	10	0	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Roman Concrete	roman concrete	15	1	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Latin	latin	15	1	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Julian Calendar	julian calendar	30	2	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Roman Numerals	roman numerals	30	2	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Arch	arch	30	2	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Thermae	thermae	30	2	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Sewerage	sewerage	30	2	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Gladiator	gladiator	30	2	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Bridge	bridge	30	2	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Roman Senate	roman senate	60	3	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Pantheon	pantheon	60	3	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Hadrian's Wall	hadrians wall	60	3	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Hypocaust	hypocaust	60	3	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Roman Law	roman law	60	3	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Dome	dome	60	3	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Circus Maximus	circus maximus	60	3	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Romance Languages	romance languages	60	3	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	July	july	85	4	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
iv6dd1bh9gay	Iocane Powder	iocane powder	100	5	1	0	t	2026-12-02 20:31:53.677	2026-12-02 20:31:53.757
2o312pqvmqvn	Pont du Gard	pont du gard	85	4	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Saturnalia	saturnalia	85	4	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Acta Diurna	acta diurna	100	5	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
2o312pqvmqvn	Insula	insula	100	5	1	0	t	2026-12-02 20:29:29.772	2026-12-02 20:29:29.823
121jfkvlxzbj	Car	car	10	0	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Bicycle	bicycle	10	0	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Bus	bus	10	0	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Truck	truck	10	0	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Motorcycle	motorcycle	10	0	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Skateboard	skateboard	15	1	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Train	train	15	1	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Shopping Cart	shopping cart	15	1	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Wheelbarrow	wheelbarrow	15	1	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Roller Skates	roller skates	15	1	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Tractor	tractor	15	1	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Wagon	wagon	15	1	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Suitcase	suitcase	15	1	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Scooter	scooter	15	1	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Office Chair	office chair	15	1	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Lawn Mower	lawn mower	30	2	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Go Kart	go kart	30	2	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Ambulance	ambulance	30	2	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Fire Engine	fire engine	30	2	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Forklift	forklift	30	2	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Golf Cart	golf cart	30	2	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Unicycle	unicycle	30	2	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
94237df89ccb	House	house	10	0	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Wall	wall	10	0	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Chimney	chimney	10	0	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	School	school	10	0	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Temple	temple	10	0	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Fort	fort	10	0	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Fireplace	fireplace	15	1	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Path	path	15	1	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Bridge	bridge	15	1	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Cottage	cottage	15	1	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Farmhouse	farmhouse	15	1	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Country House	country house	15	1	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Apartment Building	apartment building	15	1	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Elementary School	elementary school	15	1	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Library	library	15	1	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Garage	garage	15	1	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Oven	oven	30	2	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Garden Wall	garden wall	30	2	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
121jfkvlxzbj	Tricycle	tricycle	30	2	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Inline Skates	inline skates	30	2	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Stroller	stroller	30	2	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Penny Farthing	penny farthing	60	3	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Rickshaw	rickshaw	60	3	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Tuk Tuk	tuk tuk	60	3	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Chariot	chariot	60	3	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Stagecoach	stagecoach	60	3	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Covered Wagon	covered wagon	60	3	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Mine Cart	mine cart	60	3	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Pizza Cutter	pizza cutter	60	3	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Can Opener	can opener	60	3	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Computer Mouse	computer mouse	60	3	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Velocipede	velocipede	85	4	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Draisine	draisine	85	4	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Handcar	handcar	85	4	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Landau	landau	85	4	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Phaeton	phaeton	85	4	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Hansom Cab	hansom cab	85	4	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Buckboard	buckboard	85	4	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Dray	dray	85	4	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Ox Cart	ox cart	85	4	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Pedicab	pedicab	85	4	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Tumbril	tumbril	100	5	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Britzka	britzka	100	5	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Droshky	droshky	100	5	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Tarantass	tarantass	100	5	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Quadriga	quadriga	100	5	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Straddle Carrier	straddle carrier	100	5	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Noria	noria	100	5	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Treadwheel Crane	treadwheel crane	100	5	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Marshrutka	marshrutka	100	5	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
121jfkvlxzbj	Tracing Wheel	tracing wheel	100	5	1	0	t	2026-12-02 20:30:37.851	2026-12-02 20:30:37.967
94237df89ccb	Bungalow	bungalow	30	2	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Townhouse	townhouse	30	2	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Terraced House	terraced house	30	2	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Row House	row house	30	2	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Semi-Detached House	semi detached house	30	2	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Condominium Building	condominium building	30	2	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Housing Block	housing block	30	2	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Public Housing Building	public housing building	30	2	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Manor House	manor house	60	3	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Brownstone	brownstone	60	3	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Textile Mill	textile mill	60	3	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Industrial Mill	industrial mill	60	3	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Storage Building	storage building	60	3	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Winery	winery	60	3	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Brewery	brewery	60	3	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Distillery	distillery	60	3	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Storefront	storefront	60	3	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Carriage House	carriage house	60	3	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Cider House	cider house	85	4	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Boiler Firebox	boiler firebox	85	4	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Charcoal Pit	charcoal pit	85	4	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Chimney Flue	chimney flue	85	4	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Perforated Screen Wall	perforated screen wall	85	4	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Planter Pedestal	planter pedestal	85	4	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Fountain Base	fountain base	85	4	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Well Surround	well surround	85	4	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Inspection Chamber	inspection chamber	85	4	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Drainage Vault	drainage vault	85	4	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Cheese Cellar	cheese cellar	100	5	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Blast Furnace Brick Lining	blast furnace brick lining	100	5	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Boiler Setting Wall	boiler setting wall	100	5	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Rocket Mass Heater	rocket mass heater	100	5	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Groin Vault	groin vault	100	5	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
94237df89ccb	Canal Lock Chamber	canal lock chamber	100	5	1	0	t	2026-12-02 20:31:54.582	2026-12-02 20:31:54.76
1jptofpwjjny	Comedy	comedy	10	0	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Horror	horror	10	0	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Action	action	10	0	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Drama	drama	10	0	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Romance	romance	10	0	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Thriller	thriller	10	0	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Science Fiction	science fiction	10	0	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Documentary	documentary	10	0	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Animation	animation	10	0	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Western	western	10	0	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Fantasy	fantasy	15	1	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Musical	musical	15	1	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Mystery	mystery	30	2	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Adventure	adventure	30	2	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Crime	crime	30	2	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	War	war	30	2	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Historical	historical	30	2	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Biopic	biopic	30	2	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Romantic Comedy	romantic comedy	30	2	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Family	family	30	2	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Superhero	superhero	30	2	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Slasher	slasher	30	2	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Neo-Noir	neo noir	60	3	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Spaghetti Western	spaghetti western	60	3	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Space Opera	space opera	60	3	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Cyberpunk	cyberpunk	60	3	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Steampunk	steampunk	60	3	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Body Horror	body horror	60	3	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Found Footage	found footage	60	3	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Mockumentary	mockumentary	60	3	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Kaiju	kaiju	60	3	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Wuxia	wuxia	60	3	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Pinku Eiga	pinku eiga	85	4	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Chanbara	chanbara	85	4	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Jidaigeki	jidaigeki	85	4	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Tokusatsu	tokusatsu	85	4	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Sword and Sandal	sword and sandal	85	4	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Sword and Sorcery	sword and sorcery	85	4	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Ozploitation	ozploitation	85	4	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Nordic Noir	nordic noir	85	4	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Kitchen Sink Drama	kitchen sink drama	85	4	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Neorealism	neorealism	85	4	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Poliziotteschi	poliziotteschi	100	5	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Nunsploitation	nunsploitation	100	5	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Cinema Verite	cinema verite	100	5	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Direct Cinema	direct cinema	100	5	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Hyperlink Cinema	hyperlink cinema	100	5	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Slow Cinema	slow cinema	100	5	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Shomingeki	shomingeki	100	5	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Telefoni Bianchi	telefoni bianchi	100	5	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Heimatfilm	heimatfilm	100	5	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
1jptofpwjjny	Carsploitation	carsploitation	100	5	1	0	t	2026-12-02 20:30:38.658	2026-12-02 20:30:38.737
sxr9p1j00250	Age	age	10	0	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Arm	arm	10	0	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Arm Length	arm length	10	0	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Blood Pressure	blood pressure	10	0	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Body Fat	body fat	10	0	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Body Temperature	body temperature	10	0	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Heart Rate	heart rate	10	0	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Height	height	10	0	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Penis	penis	10	0	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Penis Length	penis length	10	0	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Arm Span	arm span	15	1	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Blood Sugar	blood sugar	15	1	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	BMI	bmi	15	1	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Cholesterol	cholesterol	15	1	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Dick	dick	15	1	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Eyesight	eyesight	15	1	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Hair	hair	15	1	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Leg	leg	15	1	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Pain Level	pain level	15	1	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Blood Alcohol	blood alcohol	30	2	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Blood Vessel Diameter	blood vessel diameter	30	2	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Bone Density	bone density	30	2	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Bust Size	bust size	30	2	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Feet	feet	30	2	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Foot Width	foot width	30	2	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	40-Yard Dash Time	40 yard dash time	60	3	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Cobb Angle	cobb angle	60	3	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Hearing Frequency Range	hearing frequency range	60	3	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Intracranial Pressure	intracranial pressure	60	3	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Lip Thickness	lip thickness	60	3	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Selenium	selenium	60	3	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Vitamin B3	vitamin b3	60	3	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Erythropoietin	erythropoietin	85	4	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	CYFRA 21-1	cyfra 21 1	100	5	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Femoral Neck–Shaft Angle	femoral neck shaft angle	100	5	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Galectin-3	galectin 3	100	5	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Metanephrines	metanephrines	100	5	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Neurite Length	neurite length	100	5	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Popliteal Height	popliteal height	100	5	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Sociosexuality	sociosexuality	100	5	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
sxr9p1j00250	Systemic Vascular Resistance	systemic vascular resistance	100	5	1	0	t	2026-12-02 20:30:39.67	2026-12-02 20:30:39.736
3mswyuyyct7e	Democratic Party	democratic party	10	0	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Republican Party	republican party	10	0	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Labour Party	labour party	10	0	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Conservative Party	conservative party	10	0	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Green Party	green party	10	0	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Libertarian Party	libertarian party	10	0	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Liberal Democrats	liberal democrats	15	1	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Communist Party	communist party	15	1	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Nazi Party	nazi party	15	1	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Whig Party	whig party	15	1	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Scottish National Party	scottish national party	15	1	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Reform UK	reform uk	15	1	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	UK Independence Party	uk independence party	15	1	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Liberal Party	liberal party	15	1	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Socialist Party	socialist party	15	1	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Federalist Party	federalist party	30	2	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Democratic-Republican Party	democratic republican party	30	2	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Sinn Féin	sinn fein	30	2	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
2hkgkg9wi4a5	Jude Law	jude law	85	4	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
3mswyuyyct7e	Plaid Cymru	plaid cymru	30	2	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Bull Moose Party	bull moose party	30	2	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Black Panther Party	black panther party	30	2	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	New Democratic Party	new democratic party	30	2	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Bloc Québécois	bloc quebecois	30	2	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Christian Democratic Union	christian democratic union	30	2	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Social Democratic Party of Germany	social democratic party of germany	30	2	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Know Nothing Party	know nothing party	60	3	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Free Soil Party	free soil party	60	3	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Populist Party	populist party	60	3	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Constitution Party	constitution party	60	3	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Dixiecrats	dixiecrats	60	3	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Reform Party	reform party	60	3	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Democratic Unionist Party	democratic unionist party	60	3	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Parti Québécois	parti quebecois	60	3	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Monster Raving Loony Party	monster raving loony party	60	3	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	British National Party	british national party	60	3	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Prohibition Party	prohibition party	85	4	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Anti-Masonic Party	anti masonic party	85	4	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Greenback Party	greenback party	85	4	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Working Families Party	working families party	85	4	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Forward Party	forward party	85	4	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	People's Party of Canada	peoples party of canada	85	4	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Social Democratic Party	social democratic party	85	4	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Alliance Party	alliance party	85	4	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Ulster Unionist Party	ulster unionist party	85	4	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Social Democratic and Labour Party	social democratic and labour party	85	4	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Liberty Party	liberty party	100	5	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Peace and Freedom Party	peace and freedom party	100	5	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Kadima	kadima	100	5	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Yesh Atid	yesh atid	100	5	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Shas	shas	100	5	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Trinamool Congress	trinamool congress	100	5	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Komeito	komeito	100	5	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
2hkgkg9wi4a5	Tom Cruise	tom cruise	10	0	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Brad Pitt	brad pitt	10	0	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Leonardo DiCaprio	leonardo dicaprio	10	0	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Tom Hanks	tom hanks	10	0	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Johnny Depp	johnny depp	10	0	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Dwayne Johnson	dwayne johnson	10	0	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Will Smith	will smith	10	0	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Robert Downey Jr.	robert downey jr	10	0	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Morgan Freeman	morgan freeman	10	0	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Denzel Washington	denzel washington	10	0	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Keanu Reeves	keanu reeves	15	1	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Ryan Reynolds	ryan reynolds	15	1	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Ryan Gosling	ryan gosling	15	1	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Chris Hemsworth	chris hemsworth	15	1	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Chris Evans	chris evans	15	1	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Tom Holland	tom holland	15	1	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Adam Sandler	adam sandler	15	1	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Jim Carrey	jim carrey	15	1	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Samuel L. Jackson	samuel l jackson	15	1	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Matt Damon	matt damon	15	1	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Chris Pratt	chris pratt	30	2	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Hugh Jackman	hugh jackman	30	2	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Christian Bale	christian bale	30	2	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Matthew McConaughey	matthew mcconaughey	30	2	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Ben Affleck	ben affleck	30	2	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Mark Wahlberg	mark wahlberg	30	2	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Arnold Schwarzenegger	arnold schwarzenegger	30	2	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Sylvester Stallone	sylvester stallone	30	2	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Bruce Willis	bruce willis	30	2	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Jack Nicholson	jack nicholson	30	2	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Daniel Day-Lewis	daniel day lewis	60	3	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Austin Butler	austin butler	60	3	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Javier Bardem	javier bardem	85	4	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
3mswyuyyct7e	People Power Party	people power party	100	5	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	All Progressives Congress	all progressives congress	100	5	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
3mswyuyyct7e	Freedom and Justice Party	freedom and justice party	100	5	1	0	t	2026-12-02 20:30:40.582	2026-12-02 20:30:40.649
2hkgkg9wi4a5	Mahershala Ali	mahershala ali	85	4	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Oscar Isaac	oscar isaac	85	4	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Adam Driver	adam driver	85	4	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Paul Mescal	paul mescal	85	4	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Barry Keoghan	barry keoghan	85	4	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Colin Farrell	colin farrell	85	4	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Buster Keaton	buster keaton	85	4	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	John Cazale	john cazale	100	5	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Harry Dean Stanton	harry dean stanton	100	5	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Toshiro Mifune	toshiro mifune	100	5	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Max von Sydow	max von sydow	100	5	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Peter Lorre	peter lorre	100	5	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Lon Chaney	lon chaney	100	5	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	M. Emmet Walsh	m emmet walsh	100	5	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Stellan Skarsgård	stellan skarsgard	100	5	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Tony Leung Chiu-wai	tony leung chiu wai	100	5	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
2hkgkg9wi4a5	Klaus Kinski	klaus kinski	100	5	1	0	t	2026-12-02 20:31:55.614	2026-12-02 20:31:55.662
110q8g1g5dap	Ruler	ruler	10	0	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Tape Measure	tape measure	10	0	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Scale	scale	10	0	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Thermometer	thermometer	10	0	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Stopwatch	stopwatch	10	0	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Caliper	caliper	15	1	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Micrometer	micrometer	15	1	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Protractor	protractor	15	1	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Measuring Cup	measuring cup	15	1	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Measuring Spoon	measuring spoon	15	1	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Speedometer	speedometer	15	1	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Odometer	odometer	15	1	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Altimeter	altimeter	15	1	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Pressure Gauge	pressure gauge	15	1	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Multimeter	multimeter	15	1	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Vernier Caliper	vernier caliper	30	2	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Tape Rule	tape rule	30	2	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Kitchen Scale	kitchen scale	30	2	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Bathroom Scale	bathroom scale	30	2	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Food Scale	food scale	30	2	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Laser Measure	laser measure	30	2	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Timing Light	timing light	30	2	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Goniometer	goniometer	30	2	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Hydrometer	hydrometer	30	2	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Barometer	barometer	30	2	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Planimeter	planimeter	60	3	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Transit Level	transit level	60	3	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Total Station	total station	60	3	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Surveyor's Wheel	surveyors wheel	60	3	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Chronograph	chronograph	60	3	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Manometer Tube	manometer tube	60	3	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Drafting Scale	drafting scale	60	3	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Film Gauge	film gauge	60	3	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Feeler Gauge	feeler gauge	60	3	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Ring Gauge	ring gauge	60	3	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Traveling Microscope	traveling microscope	85	4	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Optical Comparator	optical comparator	85	4	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Height Gauge	height gauge	85	4	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Surface Plate	surface plate	85	4	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Dial Indicator	dial indicator	85	4	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Test Indicator	test indicator	85	4	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Sine Bar	sine bar	85	4	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Angle Gauge	angle gauge	85	4	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Radius Gauge	radius gauge	85	4	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Thickness Gauge	thickness gauge	85	4	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Aethalometer	aethalometer	100	5	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Areometer	areometer	100	5	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Sphygmograph	sphygmograph	100	5	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Plethysmograph	plethysmograph	100	5	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Chronoscope	chronoscope	100	5	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Cathetometer	cathetometer	100	5	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Hypsometer	hypsometer	100	5	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Kymograph	kymograph	100	5	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Lactometer	lactometer	100	5	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
110q8g1g5dap	Eudiometer	eudiometer	100	5	1	0	t	2026-12-02 20:30:41.54	2026-12-02 20:30:41.604
2rjczlfl6z4i	Puma	puma	10	0	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Ferrari	ferrari	10	0	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Lacoste	lacoste	10	0	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Jaguar	jaguar	10	0	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Twitter	twitter	10	0	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Lamborghini	lamborghini	10	0	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Red Bull	red bull	15	1	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Peugeot	peugeot	15	1	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Porsche	porsche	15	1	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Ram	ram	15	1	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Ford Mustang	ford mustang	15	1	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Penguin Books	penguin books	15	1	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Playboy	playboy	15	1	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Firefox	firefox	15	1	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Linux	linux	15	1	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	WWF	wwf	15	1	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Mack Trucks	mack trucks	30	2	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Lufthansa	lufthansa	30	2	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Merrill Lynch	merrill lynch	30	2	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	The Hartford	the hartford	30	2	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Alfa Romeo	alfa romeo	30	2	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Abarth	abarth	30	2	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Shelby	shelby	30	2	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Dodge Viper	dodge viper	30	2	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Holden	holden	30	2	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Scania	scania	30	2	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Pelikan	pelikan	60	3	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Bantam Books	bantam books	60	3	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Bitdefender	bitdefender	60	3	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Dreyfus	dreyfus	60	3	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Hadoop	hadoop	60	3	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Kool	kool	60	3	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Cow & Gate	cow gate	60	3	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Red Rooster	red rooster	60	3	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Leo Beer	leo beer	60	3	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Kirin	kirin	60	3	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Chevrolet Impala	chevrolet impala	85	4	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
b08b01996e36	Boom	boom	10	0	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Crash	crash	10	0	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Pop	pop	10	0	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Bang	bang	10	0	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Splash	splash	10	0	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Thud	thud	10	0	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Clang	clang	10	0	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Beep	beep	10	0	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Ding	ding	10	0	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Click	click	10	0	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Whoosh	whoosh	15	1	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Zap	zap	15	1	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Splat	splat	15	1	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Whistle	whistle	15	1	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Buzz	buzz	15	1	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Clunk	clunk	15	1	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Thunk	thunk	15	1	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Boing	boing	15	1	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Boink	boink	15	1	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Smack	smack	15	1	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Clatter	clatter	30	2	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Bump	bump	30	2	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Whiz	whiz	30	2	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Whip Crack	whip crack	30	2	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Coin Drop	coin drop	30	2	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Plonk	plonk	30	2	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Water Slosh	water slosh	30	2	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Water Pour	water pour	30	2	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Water Spray	water spray	30	2	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Glug	glug	30	2	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Plip	plip	60	3	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Drain Gurgle	drain gurgle	60	3	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Pressure Cooker Whistle	pressure cooker whistle	60	3	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Carriage Return Bell	carriage return bell	60	3	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Propeller Whir	propeller whir	60	3	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Power Surge	power surge	60	3	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Footsteps in Water	footsteps in water	60	3	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Geiger Counter Clicking	geiger counter clicking	60	3	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Owl Wings Flapping	owl wings flapping	60	3	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Cassette Tape Eject	cassette tape eject	60	3	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Cymbal Choke	cymbal choke	100	5	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Radio Squelch	radio squelch	100	5	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Seismic Charge	seismic charge	100	5	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Sosumi Alert	sosumi alert	100	5	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
b08b01996e36	Rotary Phone Dial Return	rotary phone dial return	100	5	1	0	t	2026-12-02 20:30:42.465	2026-12-02 20:30:42.613
2rjczlfl6z4i	Plymouth Barracuda	plymouth barracuda	85	4	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Ford Pinto	ford pinto	85	4	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	AMC Eagle	amc eagle	85	4	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Pontiac Firebird	pontiac firebird	85	4	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Borzoi Books	borzoi books	100	5	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Sunbeam Tiger	sunbeam tiger	100	5	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
2rjczlfl6z4i	Triumph Stag	triumph stag	100	5	1	0	t	2026-12-02 20:31:56.536	2026-12-02 20:31:56.626
1154wxg1sd87	Skiing	skiing	10	0	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Snowboarding	snowboarding	10	0	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Snowshoeing	snowshoeing	10	0	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Sledding	sledding	10	0	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Tobogganing	tobogganing	10	0	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Cross-Country Skiing	cross country skiing	15	1	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Alpine Skiing	alpine skiing	15	1	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Downhill Skiing	downhill skiing	15	1	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Biathlon	biathlon	15	1	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Ski Jumping	ski jumping	15	1	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Freestyle Skiing	freestyle skiing	15	1	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Snowmobile Racing	snowmobile racing	15	1	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Dog Sled Racing	dog sled racing	15	1	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Telemark Skiing	telemark skiing	15	1	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Nordic Combined	nordic combined	15	1	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Slalom Skiing	slalom skiing	30	2	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Giant Slalom	giant slalom	30	2	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Super-G	super g	30	2	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Backcountry Skiing	backcountry skiing	30	2	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Mogul Skiing	mogul skiing	30	2	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Ski Touring	ski touring	30	2	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Ski Mountaineering	ski mountaineering	30	2	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Snowkiting	snowkiting	30	2	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Ski Cross	ski cross	30	2	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Snowboard Cross	snowboard cross	30	2	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Snow Golf	snow golf	60	3	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Winter Triathlon	winter triathlon	60	3	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Snow Kayaking	snow kayaking	60	3	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Ski Ballet	ski ballet	60	3	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Speed Riding	speed riding	60	3	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Luge	luge	60	3	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Skeleton	skeleton	60	3	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Bobsleigh	bobsleigh	60	3	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Snow Sled Racing	snow sled racing	60	3	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Snowboarding Slopestyle	snowboarding slopestyle	60	3	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Military Patrol	military patrol	85	4	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Fat Bike Racing	fat bike racing	85	4	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Winter Beach Volleyball	winter beach volleyball	85	4	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Snowshoe Racing	snowshoe racing	85	4	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Downhill Mountain Biking On Snow	downhill mountain biking on snow	85	4	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Snow Handball	snow handball	85	4	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Snow Cricket	snow cricket	85	4	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Snow Tennis	snow tennis	85	4	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Snow Badminton	snow badminton	85	4	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Snow Baseball	snow baseball	85	4	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Winter Pentathlon	winter pentathlon	100	5	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1154wxg1sd87	Ski Archery	ski archery	100	5	1	0	t	2026-12-02 20:30:43.468	2026-12-02 20:30:43.537
1g6polnkzay5	Bottle	bottle	10	0	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Guitar	guitar	10	0	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Violin	violin	10	0	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Shirt	shirt	10	0	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Vase	vase	15	1	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Sweater	sweater	15	1	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Flask	flask	15	1	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Cello	cello	15	1	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Bass Guitar	bass guitar	15	1	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Ukulele	ukulele	15	1	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Banjo	banjo	15	1	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Statue	statue	15	1	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Mannequin	mannequin	15	1	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Doll	doll	15	1	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Viola	viola	30	2	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Double Bass	double bass	30	2	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Mandolin	mandolin	30	2	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Jar	jar	30	2	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Jug	jug	30	2	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Decanter	decanter	30	2	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Hourglass	hourglass	30	2	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Bowling Pin	bowling pin	30	2	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Robot	robot	30	2	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Skeleton	skeleton	30	2	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Lute	lute	60	3	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Sitar	sitar	60	3	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Harp	harp	60	3	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Saxophone	saxophone	60	3	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Carafe	carafe	60	3	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Urn	urn	60	3	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Amphora	amphora	60	3	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Thermos	thermos	60	3	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Light Bulb	light bulb	60	3	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Balloon	balloon	60	3	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Balalaika	balalaika	85	4	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Bouzouki	bouzouki	85	4	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Oud	oud	85	4	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Shamisen	shamisen	85	4	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Retort	retort	85	4	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Scuba Tank	scuba tank	85	4	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Gooseneck Trailer	gooseneck trailer	85	4	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Isthmus	isthmus	85	4	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Erhu	erhu	100	5	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Charango	charango	100	5	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Pipa	pipa	100	5	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Theorbo	theorbo	100	5	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Viol	viol	100	5	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Cavaquinho	cavaquinho	100	5	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Tanpura	tanpura	100	5	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Ampoule	ampoule	100	5	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1g6polnkzay5	Cannon	cannon	100	5	1	0	t	2026-12-02 20:31:57.435	2026-12-02 20:31:57.462
1pt3573ujfz2	Club	club	10	0	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Light	light	10	0	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Time	time	10	0	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Life	life	10	0	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Gown	gown	10	0	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Fall	fall	10	0	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Shift	shift	10	0	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Owl	owl	10	0	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Stand	stand	10	0	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Sky	sky	15	1	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Vision	vision	15	1	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	School	school	15	1	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Shade	shade	15	1	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Out	out	15	1	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Watch	watch	15	1	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Terror	terror	15	1	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Dress	dress	15	1	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Shirt	shirt	15	1	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Sweats	sweats	15	1	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Crawler	crawler	30	2	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Hawk	hawk	30	2	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Train	train	30	2	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Bus	bus	30	2	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Court	court	30	2	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Fever	fever	30	2	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	In	in	30	2	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Nurse	nurse	30	2	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Porter	porter	30	2	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Spot	spot	30	2	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Heron	heron	60	3	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Soil	soil	60	3	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Flight	flight	60	3	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Clerk	clerk	60	3	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Safe	safe	85	4	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Blind	blind	85	4	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Ranger	ranger	85	4	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Monkey	monkey	85	4	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Shyamalan	shyamalan	100	5	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Letter	letter	100	5	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Lizard	lizard	100	5	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Parrot	parrot	100	5	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
1pt3573ujfz2	Blooming	blooming	100	5	1	0	t	2026-12-02 20:33:06.285	2026-12-02 20:33:06.322
\.


--
-- Data for Name: chat_logs; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.chat_logs (id, room_id, author, text, lang, is_command, source, reply, created_at) FROM stdin;
\.


--
-- Data for Name: index_batches; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.index_batches (id, client_id, source, payload_hash, prompt_count, answer_count, created_at) FROM stdin;
\.


--
-- Data for Name: prompt_spreads; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.prompt_spreads (prompt_id, version, counts, fetched_at) FROM stdin;
aqzz9h8dwcwd	2	{"10": 410, "15": 303, "30": 193, "60": 95, "85": 47, "100": 9}	2026-12-02 20:23:13.552
1fl8wor1mwk1	2	{"10": 119, "15": 82, "30": 390, "60": 314, "85": 118, "100": 64}	2026-12-02 20:23:14.187
1nqygnw1w09z	2	{"10": 220, "15": 20, "30": 462, "60": 205, "85": 99, "100": 49}	2026-12-02 20:23:15.189
1292cj18s78b	2	{"10": 71, "15": 266, "30": 338, "60": 301, "85": 89, "100": 9}	2026-12-02 20:23:16.167
2i86c64e92tj	2	{"10": 214, "15": 175, "30": 355, "60": 201, "85": 53, "100": 2}	2026-12-02 20:23:17.091
1e5hn847qstr	2	{"10": 390, "15": 186, "30": 252, "60": 187, "85": 141, "100": 6}	2026-12-02 20:23:18.039
1aifdgn8ccn8	2	{"10": 274, "15": 210, "30": 434, "60": 117, "85": 55, "100": 5}	2026-12-02 20:23:19.001
1xmgfqnsbzjv	2	{"10": 213, "15": 214, "30": 289, "60": 202, "85": 121}	2026-12-02 20:24:27.459
7103a4d4128d	2	{"10": 387, "15": 222, "30": 266, "60": 114, "85": 20}	2026-12-02 20:24:28.239
1gk9zn9g52o2	2	{"10": 446, "15": 214, "30": 176, "60": 86, "85": 63, "100": 28}	2026-12-02 20:24:29.481
ec85a8b8c025	2	{"10": 171, "15": 220, "30": 321, "60": 246, "85": 46, "100": 1}	2026-12-02 20:24:30.172
bf6e3f034965	2	{"10": 111, "15": 118, "30": 383, "60": 363, "85": 35, "100": 17}	2026-12-02 20:24:31.161
f35cae13c213	2	{"10": 105, "15": 259, "30": 326, "60": 303, "85": 16}	2026-12-02 20:24:32.118
18kk8m11cxxm	2	{"10": 314, "15": 122, "30": 411, "60": 108, "85": 68, "100": 2}	2026-12-02 20:24:32.93
pw52tf1fta59	2	{"10": 84, "15": 253, "30": 462, "60": 184, "85": 43, "100": 20}	2026-12-02 20:25:41.348
1ll42k919tza	2	{"10": 648, "15": 137, "30": 198, "60": 88, "85": 38, "100": 4}	2026-12-02 20:25:42.086
nk079zlaz20m	2	{"10": 135, "15": 158, "30": 108, "60": 440, "85": 161, "100": 2}	2026-12-02 20:25:42.981
q4wprg1j3mym	2	{"10": 579, "15": 180, "30": 199, "60": 179, "85": 64, "100": 7}	2026-12-02 20:25:43.975
1bk8vo27n6mz	2	{"10": 425, "15": 278, "30": 167, "60": 230, "85": 31, "100": 49}	2026-12-02 20:25:44.957
1am5rjzscgmb	2	{"10": 312, "15": 412, "30": 304, "60": 64, "85": 72, "100": 3}	2026-12-02 20:25:45.812
r73jzx1068vu	2	{"10": 410, "15": 202, "30": 228, "60": 30, "85": 68, "100": 75}	2026-12-02 20:25:46.76
13xfv0jzc3o8	2	{"10": 340, "15": 235, "30": 255, "60": 144, "85": 60, "100": 5}	2026-12-02 20:26:55.554
z8p7ua1h2jr7	2	{"10": 230, "15": 156, "30": 219, "60": 342, "85": 61, "100": 37}	2026-12-02 20:26:56.392
3o70eabbr6zt	2	{"10": 272, "15": 306, "30": 211, "60": 180, "85": 34, "100": 5}	2026-12-02 20:26:57.329
19u6jh7wfej2	2	{"10": 523, "15": 185, "30": 154, "60": 104, "85": 37, "100": 5}	2026-12-02 20:26:58.352
34r8yt2arp32	2	{"10": 557, "15": 285, "30": 61, "60": 67, "85": 29, "100": 8}	2026-12-02 20:26:59.262
35cykg4oy52f	2	{"10": 367, "15": 271, "30": 102, "60": 164, "85": 95, "100": 1}	2026-12-02 20:27:00.127
b11eaec2965a	2	{"10": 170, "15": 337, "30": 362, "60": 148, "85": 9}	2026-12-02 20:27:01.159
39ea7n193y5o	2	{"10": 74, "15": 295, "30": 356, "60": 218, "85": 63, "100": 1}	2026-12-02 20:28:10.975
1ee3e516ba34	2	{"10": 286, "15": 147, "30": 154, "60": 350, "85": 65, "100": 1}	2026-12-02 20:28:11.424
1fvnuq69w4jc	2	{"10": 285, "15": 231, "30": 288, "60": 169, "85": 32, "100": 6}	2026-12-02 20:28:12.383
3lri5jkjk7k1	2	{"10": 151, "15": 165, "30": 288, "60": 227, "85": 149, "100": 21}	2026-12-02 20:28:13.409
7f11d1d0d2a4	2	{"10": 160, "15": 343, "30": 305, "60": 174, "85": 18}	2026-12-02 20:28:14.29
3lvrub6d6x5p	2	{"10": 659, "15": 103, "30": 73, "60": 131, "85": 56, "100": 2}	2026-12-02 20:28:15.334
dj68m81v6eop	2	{"10": 293, "15": 264, "30": 252, "60": 182, "85": 96, "100": 10}	2026-12-02 20:28:16.269
jxf9k2emjqaq	2	{"10": 60, "15": 154, "30": 346, "60": 270, "85": 160, "100": 17}	2026-12-02 20:29:24.226
2h1jbrlmxcsz	2	{"10": 215, "15": 289, "30": 297, "60": 172, "85": 94, "100": 5}	2026-12-02 20:29:25.025
2zt1mhz9utlk	2	{"10": 289, "15": 224, "30": 368, "60": 132, "85": 57, "100": 26}	2026-12-02 20:29:26.008
1awijnj1kyn0	2	{"10": 324, "15": 217, "30": 250, "60": 215, "85": 28, "100": 14}	2026-12-02 20:29:26.91
zs166wfhiuzw	2	{"10": 185, "15": 148, "30": 367, "60": 256, "85": 46, "100": 7}	2026-12-02 20:29:27.853
fdts901xuxml	2	{"10": 320, "15": 162, "30": 175, "60": 208, "85": 92, "100": 49}	2026-12-02 20:29:28.887
2o312pqvmqvn	2	{"10": 509, "15": 213, "30": 177, "60": 99, "85": 12}	2026-12-02 20:29:29.815
121jfkvlxzbj	2	{"10": 85, "15": 293, "30": 373, "60": 213, "85": 41, "100": 12}	2026-12-02 20:30:37.952
1jptofpwjjny	2	{"10": 319, "15": 159, "30": 350, "60": 166, "85": 27}	2026-12-02 20:30:38.726
sxr9p1j00250	2	{"10": 219, "15": 273, "30": 277, "60": 195, "85": 48, "100": 3}	2026-12-02 20:30:39.723
3mswyuyyct7e	2	{"10": 516, "15": 214, "30": 165, "60": 183, "85": 110, "100": 12}	2026-12-02 20:30:40.637
110q8g1g5dap	2	{"10": 289, "15": 344, "30": 273, "60": 72, "85": 51, "100": 3}	2026-12-02 20:30:41.589
b08b01996e36	2	{"10": 345, "15": 332, "30": 243, "60": 78, "85": 9}	2026-12-02 20:30:42.513
1154wxg1sd87	2	{"10": 394, "15": 318, "30": 121, "60": 263, "85": 109, "100": 4}	2026-12-02 20:30:43.525
11b9maeazi1i	2	{"10": 156, "15": 262, "30": 331, "60": 224, "85": 68, "100": 6}	2026-12-02 20:31:51.963
20ffce71vrnr	2	{"10": 43, "15": 84, "30": 320, "60": 348, "85": 172, "100": 34}	2026-12-02 20:31:52.715
iv6dd1bh9gay	2	{"10": 314, "15": 184, "30": 192, "60": 214, "85": 91, "100": 8}	2026-12-02 20:31:53.752
94237df89ccb	2	{"10": 244, "15": 212, "30": 426, "60": 125, "85": 14, "100": 1}	2026-12-02 20:31:54.754
2hkgkg9wi4a5	2	{"10": 133, "15": 215, "30": 267, "60": 229, "85": 148, "100": 10}	2026-12-02 20:31:55.655
2rjczlfl6z4i	2	{"10": 446, "15": 287, "30": 177, "60": 87, "85": 22, "100": 1}	2026-12-02 20:31:56.622
1g6polnkzay5	2	{"10": 311, "15": 293, "30": 218, "60": 154, "85": 28, "100": 17}	2026-12-02 20:31:57.457
1pt3573ujfz2	2	{"10": 365, "15": 172, "30": 259, "60": 198, "85": 58, "100": 13}	2026-12-02 20:33:06.318
\.


--
-- Data for Name: prompts; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.prompts (id, text, text_norm, cat, level, deal_seen, first_seen_at, last_seen_at, created_at, updated_at) FROM stdin;
aqzz9h8dwcwd	Name a computer brand	name a computer brand	level:1 brand	1	1	2026-12-02 20:23:13.321	2026-12-02 20:23:13.321	2026-12-02 20:23:13.321	2026-12-02 20:23:13.321
1fl8wor1mwk1	Name a language	name a language	level:1	1	1	2026-12-02 20:23:14.146	2026-12-02 20:23:14.146	2026-12-02 20:23:14.146	2026-12-02 20:23:14.146
1nqygnw1w09z	Name a metal	name a metal	level:1	1	1	2026-12-02 20:23:15.138	2026-12-02 20:23:15.138	2026-12-02 20:23:15.138	2026-12-02 20:23:15.138
1292cj18s78b	Name something that flies	name something that flies	level:2	2	1	2026-12-02 20:23:16.056	2026-12-02 20:23:16.056	2026-12-02 20:23:16.056	2026-12-02 20:23:16.056
2i86c64e92tj	Name something that is flammable	name something that is flammable	level:2	2	1	2026-12-02 20:23:17.031	2026-12-02 20:23:17.031	2026-12-02 20:23:17.031	2026-12-02 20:23:17.031
1e5hn847qstr	Name a coffee brand	name a coffee brand	level:2 drink brand	2	1	2026-12-02 20:23:17.987	2026-12-02 20:23:17.987	2026-12-02 20:23:17.987	2026-12-02 20:23:17.987
1aifdgn8ccn8	Name a fictional detective from TV	name a fictional detective from tv	level:3 person media	3	1	2026-12-02 20:23:18.957	2026-12-02 20:23:18.957	2026-12-02 20:23:18.957	2026-12-02 20:23:18.957
1xmgfqnsbzjv	Name a drink served in a can	name a drink served in a can	level:1 drink	1	1	2026-12-02 20:24:27.33	2026-12-02 20:24:27.33	2026-12-02 20:24:27.33	2026-12-02 20:24:27.33
7103a4d4128d	Name something that can get tangled	name something that can get tangled	level:1	1	1	2026-12-02 20:24:28.177	2026-12-02 20:24:28.177	2026-12-02 20:24:28.177	2026-12-02 20:24:28.177
1gk9zn9g52o2	Name a watch brand	name a watch brand	level:1 brand	1	1	2026-12-02 20:24:29.379	2026-12-02 20:24:29.379	2026-12-02 20:24:29.379	2026-12-02 20:24:29.379
ec85a8b8c025	Name something people attach to a belt	name something people attach to a belt	level:2 person	2	1	2026-12-02 20:24:30.119	2026-12-02 20:24:30.119	2026-12-02 20:24:30.119	2026-12-02 20:24:30.119
bf6e3f034965	Name something people carry on a key ring	name something people carry on a key ring	level:2 person	2	1	2026-12-02 20:24:31.082	2026-12-02 20:24:31.082	2026-12-02 20:24:31.082	2026-12-02 20:24:31.082
f35cae13c213	Name something people duck under	name something people duck under	level:2 person	2	1	2026-12-02 20:24:32.039	2026-12-02 20:24:32.039	2026-12-02 20:24:32.039	2026-12-02 20:24:32.039
18kk8m11cxxm	Name a lizard	name a lizard	level:3	3	1	2026-12-02 20:24:32.897	2026-12-02 20:24:32.897	2026-12-02 20:24:32.897	2026-12-02 20:24:32.897
pw52tf1fta59	Name a mode of transportation	name a mode of transportation	level:1	1	1	2026-12-02 20:25:41.295	2026-12-02 20:25:41.295	2026-12-02 20:25:41.295	2026-12-02 20:25:41.295
1ll42k919tza	Name a mythical creature with wings	name a mythical creature with wings	level:2	2	1	2026-12-02 20:25:42.036	2026-12-02 20:25:42.036	2026-12-02 20:25:42.036	2026-12-02 20:25:42.036
nk079zlaz20m	Name a solo sport	name a solo sport	level:2 sport	2	1	2026-12-02 20:25:42.953	2026-12-02 20:25:42.953	2026-12-02 20:25:42.953	2026-12-02 20:25:42.953
q4wprg1j3mym	Name a fish that lives in coral reefs	name a fish that lives in coral reefs	level:3 animal	3	1	2026-12-02 20:25:43.942	2026-12-02 20:25:43.942	2026-12-02 20:25:43.942	2026-12-02 20:25:43.942
1bk8vo27n6mz	Name a piece of furniture for storing things	name a piece of furniture for storing things	level:3 object	3	1	2026-12-02 20:25:44.863	2026-12-02 20:25:44.863	2026-12-02 20:25:44.863	2026-12-02 20:25:44.863
1am5rjzscgmb	Name a thing made of paper	name a thing made of paper	level:3 object	3	1	2026-12-02 20:25:45.779	2026-12-02 20:25:45.779	2026-12-02 20:25:45.779	2026-12-02 20:25:45.779
r73jzx1068vu	Name a capital city in Asia	name a capital city in asia	level:3 place	3	1	2026-12-02 20:25:46.714	2026-12-02 20:25:46.714	2026-12-02 20:25:46.714	2026-12-02 20:25:46.714
13xfv0jzc3o8	Name an animal with stripes or spots	name an animal with stripes or spots	level:1 animal	1	1	2026-12-02 20:26:55.481	2026-12-02 20:26:55.481	2026-12-02 20:26:55.481	2026-12-02 20:26:55.481
z8p7ua1h2jr7	Name a body part with two vowels	name a body part with two vowels	level:1 body	1	1	2026-12-02 20:26:56.357	2026-12-02 20:26:56.357	2026-12-02 20:26:56.357	2026-12-02 20:26:56.357
3o70eabbr6zt	Name something soft	name something soft	level:2	2	1	2026-12-02 20:26:57.299	2026-12-02 20:26:57.299	2026-12-02 20:26:57.299	2026-12-02 20:26:57.299
19u6jh7wfej2	Name a sausage made with pork	name a sausage made with pork	level:3	3	1	2026-12-02 20:26:58.226	2026-12-02 20:26:58.226	2026-12-02 20:26:58.226	2026-12-02 20:26:58.226
34r8yt2arp32	Name a World Cup winner	name a world cup winner	level:3	3	1	2026-12-02 20:26:59.2	2026-12-02 20:26:59.2	2026-12-02 20:26:59.2	2026-12-02 20:26:59.2
35cykg4oy52f	Name a famous fictional mouse or rat	name a famous fictional mouse or rat	level:3 person	3	1	2026-12-02 20:27:00.094	2026-12-02 20:27:00.094	2026-12-02 20:27:00.094	2026-12-02 20:27:00.094
b11eaec2965a	Name a problem a house can have	name a problem a house can have	level:4	4	1	2026-12-02 20:27:01.113	2026-12-02 20:27:01.113	2026-12-02 20:27:01.113	2026-12-02 20:27:01.113
39ea7n193y5o	Name a move or trick in a sport	name a move or trick in a sport	level:2 sport	2	1	2026-12-02 20:28:10.839	2026-12-02 20:28:10.839	2026-12-02 20:28:10.839	2026-12-02 20:28:10.839
1ee3e516ba34	Name something people put under a leak	name something people put under a leak	level:2 person	2	1	2026-12-02 20:28:11.371	2026-12-02 20:28:11.371	2026-12-02 20:28:11.371	2026-12-02 20:28:11.371
1fvnuq69w4jc	Name something listed on a nutrition facts label	name something listed on a nutrition facts label	level:2	2	1	2026-12-02 20:28:12.349	2026-12-02 20:28:12.349	2026-12-02 20:28:12.349	2026-12-02 20:28:12.349
3lri5jkjk7k1	Name a footballer	name a footballer	level:2	2	1	2026-12-02 20:28:13.343	2026-12-02 20:28:13.343	2026-12-02 20:28:13.343	2026-12-02 20:28:13.343
7f11d1d0d2a4	Name something people use to get a better grip	name something people use to get a better grip	level:3 person	3	1	2026-12-02 20:28:14.236	2026-12-02 20:28:14.236	2026-12-02 20:28:14.236	2026-12-02 20:28:14.236
3lvrub6d6x5p	Name a famous person named Anna or Anne	name a famous person named anna or anne	level:4 person	4	1	2026-12-02 20:28:15.266	2026-12-02 20:28:15.266	2026-12-02 20:28:15.266	2026-12-02 20:28:15.266
dj68m81v6eop	Name a liquor brand	name a liquor brand	level:4 brand	4	1	2026-12-02 20:28:16.213	2026-12-02 20:28:16.213	2026-12-02 20:28:16.213	2026-12-02 20:28:16.213
jxf9k2emjqaq	Name a weapon	name a weapon	level:2	2	1	2026-12-02 20:29:24.145	2026-12-02 20:29:24.145	2026-12-02 20:29:24.145	2026-12-02 20:29:24.145
2h1jbrlmxcsz	Name a monster	name a monster	level:2	2	1	2026-12-02 20:29:24.963	2026-12-02 20:29:24.963	2026-12-02 20:29:24.963	2026-12-02 20:29:24.963
2zt1mhz9utlk	Name a country that gained independence in the 20th century	name a country that gained independence in the 20th century	level:2 place	2	1	2026-12-02 20:29:25.961	2026-12-02 20:29:25.961	2026-12-02 20:29:25.961	2026-12-02 20:29:25.961
1awijnj1kyn0	Name a thing that is hollow	name a thing that is hollow	level:2 object	2	1	2026-12-02 20:29:26.86	2026-12-02 20:29:26.86	2026-12-02 20:29:26.86	2026-12-02 20:29:26.86
zs166wfhiuzw	Name a TV sidekick or best friend	name a tv sidekick or best friend	level:2 media	2	1	2026-12-02 20:29:27.812	2026-12-02 20:29:27.812	2026-12-02 20:29:27.812	2026-12-02 20:29:27.812
fdts901xuxml	Name a water body in North America	name a water body in north america	level:3 body	3	1	2026-12-02 20:29:28.832	2026-12-02 20:29:28.832	2026-12-02 20:29:28.832	2026-12-02 20:29:28.832
2o312pqvmqvn	Name something the ancient Romans built or gave us	name something the ancient romans built or gave us	level:4	4	1	2026-12-02 20:29:29.781	2026-12-02 20:29:29.781	2026-12-02 20:29:29.781	2026-12-02 20:29:29.781
121jfkvlxzbj	Name something with wheels	name something with wheels	level:1	1	1	2026-12-02 20:30:37.853	2026-12-02 20:30:37.853	2026-12-02 20:30:37.853	2026-12-02 20:30:37.853
1jptofpwjjny	Name a genre of film	name a genre of film	level:1 media	1	1	2026-12-02 20:30:38.668	2026-12-02 20:30:38.668	2026-12-02 20:30:38.668	2026-12-02 20:30:38.668
sxr9p1j00250	Name something you can measure about the human body	name something you can measure about the human body	level:2 body verb	2	1	2026-12-02 20:30:39.672	2026-12-02 20:30:39.672	2026-12-02 20:30:39.672	2026-12-02 20:30:39.672
3mswyuyyct7e	Name a political party	name a political party	level:2	2	1	2026-12-02 20:30:40.585	2026-12-02 20:30:40.585	2026-12-02 20:30:40.585	2026-12-02 20:30:40.585
110q8g1g5dap	Name a tool used for measuring	name a tool used for measuring	level:3 object	3	1	2026-12-02 20:30:41.545	2026-12-02 20:30:41.545	2026-12-02 20:30:41.545	2026-12-02 20:30:41.545
b08b01996e36	Name a sound effect	name a sound effect	level:3	3	1	2026-12-02 20:30:42.467	2026-12-02 20:30:42.467	2026-12-02 20:30:42.467	2026-12-02 20:30:42.467
1154wxg1sd87	Name a sport played on snow	name a sport played on snow	level:3 sport	3	1	2026-12-02 20:30:43.473	2026-12-02 20:30:43.473	2026-12-02 20:30:43.473	2026-12-02 20:30:43.473
11b9maeazi1i	Name a card game with a deck	name a card game with a deck	level:1 media	1	1	2026-12-02 20:31:51.93	2026-12-02 20:31:51.93	2026-12-02 20:31:51.93	2026-12-02 20:31:51.93
20ffce71vrnr	Name a nationality	name a nationality	level:1	1	1	2026-12-02 20:31:52.684	2026-12-02 20:31:52.684	2026-12-02 20:31:52.684	2026-12-02 20:31:52.684
iv6dd1bh9gay	Name something that is poisonous	name something that is poisonous	level:2	2	1	2026-12-02 20:31:53.678	2026-12-02 20:31:53.678	2026-12-02 20:31:53.678	2026-12-02 20:31:53.678
94237df89ccb	Name something people build from bricks	name something people build from bricks	level:2 person	2	1	2026-12-02 20:31:54.584	2026-12-02 20:31:54.584	2026-12-02 20:31:54.584	2026-12-02 20:31:54.584
2hkgkg9wi4a5	Name an actor	name an actor	level:3 person	3	1	2026-12-02 20:31:55.617	2026-12-02 20:31:55.617	2026-12-02 20:31:55.617	2026-12-02 20:31:55.617
2rjczlfl6z4i	Name a brand with an animal in its logo	name a brand with an animal in its logo	level:3 animal brand	3	1	2026-12-02 20:31:56.537	2026-12-02 20:31:56.537	2026-12-02 20:31:56.537	2026-12-02 20:31:56.537
1g6polnkzay5	Name something with a neck that isn't alive	name something with a neck that isnt alive	level:4	4	1	2026-12-02 20:31:57.436	2026-12-02 20:31:57.436	2026-12-02 20:31:57.436	2026-12-02 20:31:57.436
1pt3573ujfz2	Name a word that can follow "night"	name a word that can follow night	level:1	1	1	2026-12-02 20:33:06.286	2026-12-02 20:33:06.286	2026-12-02 20:33:06.286	2026-12-02 20:33:06.286
\.


--
-- Data for Name: scrape_jobs; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.scrape_jobs (id, kind, status, cursor, stats, error, started_at, finished_at) FROM stdin;
8c2a0a7f-46ce-4c6d-bb75-63187ba7cbc0	crawl	done	{"lastDealAt": "2026-12-02T20:31:51.988Z", "lastPromptId": "11b9maeazi1i", "totalPromptBank": 2494}	{"deals": 9, "errors": 0, "promptsSeen": 63, "answersIndexed": 2845, "promptsIndexed": 57, "promptsSkipped": 0, "stoppedBecause": "time", "spreadsRefreshed": 0}	\N	2026-12-02 20:22:04.356	2026-12-02 20:33:06.334
\.


--
-- Name: answer_observations_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.answer_observations_id_seq', 2845, true);


--
-- Name: chat_logs_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.chat_logs_id_seq', 1, false);


--
-- Name: _prisma_migrations _prisma_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public._prisma_migrations
    ADD CONSTRAINT _prisma_migrations_pkey PRIMARY KEY (id);


--
-- Name: answer_observations answer_observations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.answer_observations
    ADD CONSTRAINT answer_observations_pkey PRIMARY KEY (id);


--
-- Name: answers answers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.answers
    ADD CONSTRAINT answers_pkey PRIMARY KEY (prompt_id, text);


--
-- Name: chat_logs chat_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.chat_logs
    ADD CONSTRAINT chat_logs_pkey PRIMARY KEY (id);


--
-- Name: index_batches index_batches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.index_batches
    ADD CONSTRAINT index_batches_pkey PRIMARY KEY (id);


--
-- Name: prompt_spreads prompt_spreads_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prompt_spreads
    ADD CONSTRAINT prompt_spreads_pkey PRIMARY KEY (prompt_id);


--
-- Name: prompts prompts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prompts
    ADD CONSTRAINT prompts_pkey PRIMARY KEY (id);


--
-- Name: scrape_jobs scrape_jobs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.scrape_jobs
    ADD CONSTRAINT scrape_jobs_pkey PRIMARY KEY (id);


--
-- Name: answer_observations_created_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX answer_observations_created_at_idx ON public.answer_observations USING btree (created_at);


--
-- Name: answer_observations_dedupe_key_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX answer_observations_dedupe_key_key ON public.answer_observations USING btree (dedupe_key);


--
-- Name: answer_observations_kind_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX answer_observations_kind_idx ON public.answer_observations USING btree (kind);


--
-- Name: answer_observations_prompt_id_answer_norm_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX answer_observations_prompt_id_answer_norm_idx ON public.answer_observations USING btree (prompt_id, answer_norm);


--
-- Name: answers_prompt_id_value_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX answers_prompt_id_value_idx ON public.answers USING btree (prompt_id, value);


--
-- Name: answers_text_norm_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX answers_text_norm_idx ON public.answers USING btree (text_norm);


--
-- Name: answers_text_norm_trgm_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX answers_text_norm_trgm_idx ON public.answers USING gin (text_norm public.gin_trgm_ops);


--
-- Name: chat_logs_created_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX chat_logs_created_at_idx ON public.chat_logs USING btree (created_at);


--
-- Name: index_batches_client_id_created_at_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_batches_client_id_created_at_idx ON public.index_batches USING btree (client_id, created_at);


--
-- Name: index_batches_payload_hash_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_batches_payload_hash_key ON public.index_batches USING btree (payload_hash);


--
-- Name: prompts_level_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX prompts_level_idx ON public.prompts USING btree (level);


--
-- Name: prompts_text_norm_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX prompts_text_norm_idx ON public.prompts USING btree (text_norm);


--
-- Name: prompts_text_norm_trgm_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX prompts_text_norm_trgm_idx ON public.prompts USING gin (text_norm public.gin_trgm_ops);


--
-- Name: scrape_jobs_kind_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX scrape_jobs_kind_status_idx ON public.scrape_jobs USING btree (kind, status);


--
-- Name: answer_observations answer_observations_prompt_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.answer_observations
    ADD CONSTRAINT answer_observations_prompt_id_fkey FOREIGN KEY (prompt_id) REFERENCES public.prompts(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: answers answers_prompt_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.answers
    ADD CONSTRAINT answers_prompt_id_fkey FOREIGN KEY (prompt_id) REFERENCES public.prompts(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- Name: prompt_spreads prompt_spreads_prompt_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.prompt_spreads
    ADD CONSTRAINT prompt_spreads_prompt_id_fkey FOREIGN KEY (prompt_id) REFERENCES public.prompts(id) ON UPDATE CASCADE ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--

\unrestrict 7sjpICb4qrzD3sNZYgmww4lk9IXvZJaSTzCQQrb7Pb4izVjRkNkOJc2hVKLcjor

