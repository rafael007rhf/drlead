-- AlterTable
ALTER TABLE "Empreendimento" ALTER COLUMN "tipologias" DROP NOT NULL,
ALTER COLUMN "tipologias" SET DATA TYPE TEXT,
ALTER COLUMN "precoAPartir" SET DATA TYPE TEXT;
