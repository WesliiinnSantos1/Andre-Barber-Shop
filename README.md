# André Barber Shop

Site estático (HTML/CSS/JavaScript) com agendamento conectado ao Supabase e pronto para GitHub Pages.

## Arquivos
- `index.html`: site completo, responsivo e integração com Supabase.
- `schema.sql`: tabela, índice único e funções RPC protegidas para agendar/consultar/remarcar/cancelar.
- `assets/logo.png`: coloque aqui o logo original da barbearia.

## 1. Configurar o Supabase
1. Crie um projeto em https://supabase.com/.
2. Abra **SQL Editor** → **New query**.
3. Cole todo o conteúdo de `schema.sql` e clique em **Run**.
4. Em **Project Settings → API** (ou **Connect**), copie:
   - Project URL
   - chave `anon` / `publishable` (a chave pública do projeto).
5. Abra `index.html` e localize `SUPABASE_URL` e `SUPABASE_ANON_KEY` no início do JavaScript.
6. Substitua os textos `COLE_AQUI...` pelos valores do seu projeto.

**Nunca coloque `service_role` ou secret key no site.** O HTML é público.

## 2. Colocar o logo
Substitua `assets/logo.png` pelo arquivo de logo da André Barber Shop, mantendo exatamente esse nome. Se o arquivo não existir, o site mostra um ícone provisório.

## 3. Publicar no GitHub Pages
1. Crie um repositório chamado `andre-barber-shop` (ou outro nome).
2. Envie `index.html`, `schema.sql`, `README.md` e a pasta `assets`.
3. No GitHub, abra **Settings → Pages**.
4. Em **Build and deployment**, selecione **Deploy from a branch**.
5. Escolha a branch `main` e a pasta `/ (root)`, depois salve.
6. Aguarde a publicação e abra o endereço informado pelo GitHub Pages.

## 4. Testar antes de divulgar
- Cadastre um agendamento de teste.
- Confira se o horário fica indisponível ao recarregar.
- Tente reservar o mesmo horário em outra aba: o banco deve rejeitar a duplicidade.
- Consulte com nome + telefone.
- Teste remarcar e cancelar; o horário cancelado deve voltar a ficar livre.
- Teste o botão de WhatsApp em celular e computador.

## Observações de segurança e funcionamento
- A tabela não permite leitura/alteração direta pelo papel público; o site usa funções RPC específicas.
- O índice único no banco impede reservas simultâneas para o mesmo dia e horário.
- A consulta usa nome + telefone sem OTP, conforme solicitado. Isso não é autenticação forte: alguém que conheça esses dois dados poderá consultar/alterar/cancelar a reserva. Para operação comercial com dados pessoais, o ideal é adicionar uma etapa de autenticação ou um backend com controles adicionais.
- O agendamento não dispara mensagem sozinho. Após salvar, o navegador abre o WhatsApp com a mensagem pronta para o cliente enviar.
- O horário de atendimento é fixo de 08:00 a 20:00, de hora em hora. Não há calendário de feriados/folgas configurado.
