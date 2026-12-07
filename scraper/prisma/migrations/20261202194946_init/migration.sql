-- CreateEnum
CREATE TYPE "ObservationKind" AS ENUM ('BANK', 'ACCEPTED', 'REJECTED', 'MANUAL');

-- CreateTable
CREATE TABLE "prompts" (
    "id" TEXT NOT NULL,
    "text" TEXT NOT NULL,
    "text_norm" TEXT NOT NULL,
    "cat" TEXT NOT NULL DEFAULT '',
    "level" INTEGER,
    "deal_seen" INTEGER NOT NULL DEFAULT 0,
    "first_seen_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "last_seen_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "prompts_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "answers" (
    "prompt_id" TEXT NOT NULL,
    "text" TEXT NOT NULL,
    "text_norm" TEXT NOT NULL,
    "value" INTEGER NOT NULL DEFAULT 0,
    "tier" INTEGER,
    "confirmations" INTEGER NOT NULL DEFAULT 0,
    "contradictions" INTEGER NOT NULL DEFAULT 0,
    "verified" BOOLEAN NOT NULL DEFAULT false,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "answers_pkey" PRIMARY KEY ("prompt_id","text")
);

-- CreateTable
CREATE TABLE "answer_observations" (
    "id" BIGSERIAL NOT NULL,
    "dedupe_key" TEXT NOT NULL,
    "prompt_id" TEXT NOT NULL,
    "answer_text" TEXT NOT NULL,
    "answer_norm" TEXT NOT NULL,
    "kind" "ObservationKind" NOT NULL,
    "tier" INTEGER,
    "points" INTEGER,
    "source" TEXT NOT NULL DEFAULT 'scraper',
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "answer_observations_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "prompt_spreads" (
    "prompt_id" TEXT NOT NULL,
    "version" INTEGER NOT NULL DEFAULT 2,
    "counts" JSONB NOT NULL,
    "fetched_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "prompt_spreads_pkey" PRIMARY KEY ("prompt_id")
);

-- CreateTable
CREATE TABLE "index_batches" (
    "id" TEXT NOT NULL,
    "client_id" TEXT NOT NULL,
    "source" TEXT NOT NULL,
    "payload_hash" TEXT NOT NULL,
    "prompt_count" INTEGER NOT NULL,
    "answer_count" INTEGER NOT NULL,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "index_batches_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "chat_logs" (
    "id" BIGSERIAL NOT NULL,
    "room_id" TEXT,
    "author" TEXT NOT NULL,
    "text" TEXT NOT NULL,
    "lang" TEXT NOT NULL DEFAULT 'english',
    "is_command" BOOLEAN NOT NULL DEFAULT false,
    "source" TEXT NOT NULL DEFAULT 'userscript',
    "reply" TEXT,
    "created_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "chat_logs_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "scrape_jobs" (
    "id" TEXT NOT NULL,
    "kind" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'running',
    "cursor" JSONB,
    "stats" JSONB,
    "error" TEXT,
    "started_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "finished_at" TIMESTAMP(3),

    CONSTRAINT "scrape_jobs_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "prompts_text_norm_idx" ON "prompts"("text_norm");

-- CreateIndex
CREATE INDEX "prompts_level_idx" ON "prompts"("level");

-- CreateIndex
CREATE INDEX "answers_prompt_id_value_idx" ON "answers"("prompt_id", "value");

-- CreateIndex
CREATE INDEX "answers_text_norm_idx" ON "answers"("text_norm");

-- CreateIndex
CREATE UNIQUE INDEX "answer_observations_dedupe_key_key" ON "answer_observations"("dedupe_key");

-- CreateIndex
CREATE INDEX "answer_observations_prompt_id_answer_norm_idx" ON "answer_observations"("prompt_id", "answer_norm");

-- CreateIndex
CREATE INDEX "answer_observations_kind_idx" ON "answer_observations"("kind");

-- CreateIndex
CREATE INDEX "answer_observations_created_at_idx" ON "answer_observations"("created_at");

-- CreateIndex
CREATE UNIQUE INDEX "index_batches_payload_hash_key" ON "index_batches"("payload_hash");

-- CreateIndex
CREATE INDEX "index_batches_client_id_created_at_idx" ON "index_batches"("client_id", "created_at");

-- CreateIndex
CREATE INDEX "chat_logs_created_at_idx" ON "chat_logs"("created_at");

-- CreateIndex
CREATE INDEX "scrape_jobs_kind_status_idx" ON "scrape_jobs"("kind", "status");

-- AddForeignKey
ALTER TABLE "answers" ADD CONSTRAINT "answers_prompt_id_fkey" FOREIGN KEY ("prompt_id") REFERENCES "prompts"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "answer_observations" ADD CONSTRAINT "answer_observations_prompt_id_fkey" FOREIGN KEY ("prompt_id") REFERENCES "prompts"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "prompt_spreads" ADD CONSTRAINT "prompt_spreads_prompt_id_fkey" FOREIGN KEY ("prompt_id") REFERENCES "prompts"("id") ON DELETE CASCADE ON UPDATE CASCADE;
