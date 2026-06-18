-- CreateEnum
CREATE TYPE "LeadStatus" AS ENUM ('NOVO', 'QUALIFICACAO', 'QUENTE', 'MORNO', 'FRIO', 'VISITA_AGENDADA');

-- CreateEnum
CREATE TYPE "AutorMensagem" AS ENUM ('LEAD', 'IA', 'CORRETOR');

-- CreateTable
CREATE TABLE "Lead" (
    "id" TEXT NOT NULL,
    "nome" TEXT,
    "telefone" TEXT NOT NULL,
    "email" TEXT,
    "origem" TEXT,
    "status" "LeadStatus" NOT NULL DEFAULT 'NOVO',
    "score" INTEGER NOT NULL DEFAULT 0,
    "estadoAtual" TEXT NOT NULL DEFAULT 'INICIO',
    "aiAtivo" BOOLEAN NOT NULL DEFAULT true,
    "consentidoEm" TIMESTAMP(3),
    "empreendimento" TEXT,
    "trelloCardId" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Lead_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Conversa" (
    "id" TEXT NOT NULL,
    "leadId" TEXT NOT NULL,
    "autor" "AutorMensagem" NOT NULL,
    "conteudo" TEXT NOT NULL,
    "waMessageId" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "Conversa_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Qualificacao" (
    "id" TEXT NOT NULL,
    "leadId" TEXT NOT NULL,
    "entrada" TEXT,
    "financiamento" TEXT,
    "formaPagamento" TEXT,
    "credito" TEXT,
    "urgencia" TEXT,
    "interesse" TEXT,
    "cidade" TEXT,
    "quartos" INTEGER,
    "finalidade" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Qualificacao_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "ResumoIA" (
    "id" TEXT NOT NULL,
    "leadId" TEXT NOT NULL,
    "resumo" TEXT NOT NULL,
    "objecoes" TEXT[],
    "ganchos" TEXT[],
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "ResumoIA_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "EventoFunil" (
    "id" TEXT NOT NULL,
    "leadId" TEXT NOT NULL,
    "tipo" TEXT NOT NULL,
    "origem" TEXT NOT NULL,
    "metadata" JSONB,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "EventoFunil_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Usuario" (
    "id" TEXT NOT NULL,
    "email" TEXT NOT NULL,
    "nome" TEXT NOT NULL,
    "role" TEXT NOT NULL DEFAULT 'CORRETOR',
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Usuario_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Empreendimento" (
    "id" TEXT NOT NULL,
    "nome" TEXT NOT NULL,
    "descricao" TEXT,
    "tipologias" TEXT[],
    "precoAPartir" DECIMAL(65,30),
    "localizacao" TEXT,
    "decoradoEnd" TEXT,
    "faq" JSONB,
    "ativo" BOOLEAN NOT NULL DEFAULT true,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Empreendimento_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "Lead_telefone_key" ON "Lead"("telefone");

-- CreateIndex
CREATE INDEX "Lead_status_idx" ON "Lead"("status");

-- CreateIndex
CREATE UNIQUE INDEX "Conversa_waMessageId_key" ON "Conversa"("waMessageId");

-- CreateIndex
CREATE INDEX "Conversa_leadId_idx" ON "Conversa"("leadId");

-- CreateIndex
CREATE UNIQUE INDEX "Qualificacao_leadId_key" ON "Qualificacao"("leadId");

-- CreateIndex
CREATE UNIQUE INDEX "ResumoIA_leadId_key" ON "ResumoIA"("leadId");

-- CreateIndex
CREATE INDEX "EventoFunil_leadId_idx" ON "EventoFunil"("leadId");

-- CreateIndex
CREATE UNIQUE INDEX "Usuario_email_key" ON "Usuario"("email");

-- AddForeignKey
ALTER TABLE "Conversa" ADD CONSTRAINT "Conversa_leadId_fkey" FOREIGN KEY ("leadId") REFERENCES "Lead"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Qualificacao" ADD CONSTRAINT "Qualificacao_leadId_fkey" FOREIGN KEY ("leadId") REFERENCES "Lead"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ResumoIA" ADD CONSTRAINT "ResumoIA_leadId_fkey" FOREIGN KEY ("leadId") REFERENCES "Lead"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "EventoFunil" ADD CONSTRAINT "EventoFunil_leadId_fkey" FOREIGN KEY ("leadId") REFERENCES "Lead"("id") ON DELETE CASCADE ON UPDATE CASCADE;
