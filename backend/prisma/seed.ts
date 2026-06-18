import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

async function main() {
  const nome = 'Residencial Aurora';

  // Idempotente: não duplica se rodar o seed mais de uma vez.
  const existente = await prisma.empreendimento.findFirst({ where: { nome } });
  if (existente) {
    console.log(
      `ℹ️  Empreendimento "${nome}" já existe (id: ${existente.id}) — seed ignorado.`,
    );
    return;
  }

  const empreendimento = await prisma.empreendimento.create({
    data: {
      nome,
      descricao: 'Empreendimento de alto padrão com 2 e 3 dormitórios',
      tipologias: '2 e 3 dormitórios',
      precoAPartir: 'R$ 420.000',
      localizacao: 'Bairro Jardins, próximo ao Parque Central',
      decoradoEnd: 'Av. das Flores, 1200 — aberto sáb e dom das 9h às 17h',
      faq: {
        'Tem vaga de garagem?':
          'Sim, 1 vaga inclusa em todas as unidades. Opção de 2 vagas disponível.',
        'Qual o prazo de entrega?': 'Previsão de entrega: dezembro de 2026.',
        'Aceita FGTS?': 'Sim, aceitamos FGTS como parte do pagamento.',
        'Tem área de lazer?':
          'Sim: piscina, academia, salão de festas e playground.',
        'Qual o valor do condomínio?':
          'Estimativa de R$ 450/mês. Valor oficial na visita.',
      },
      ativo: true,
    },
  });

  console.log(
    `✅ Empreendimento criado: ${empreendimento.nome} (id: ${empreendimento.id})`,
  );
}

main()
  .catch((e) => {
    console.error('❌ Erro no seed:', e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
