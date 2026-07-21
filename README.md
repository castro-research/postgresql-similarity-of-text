# Postgres Similarity of Text

O Objetivo desse estudo é avaliar o custo de usar [Full Text Search](https://www.postgresql.org/docs/current/datatype-textsearch.html) + [Trigram Matching](https://www.postgresql.org/docs/current/pgtrgm.html) com PostgreSQL.

# Por que? 

Postgres vem ganhando cada vez mais responsabilidade, como busca [Geo-espacial](https://postgis.net/), armazenamento de [dados não estruturados](https://www.postgresql.org/docs/current/datatype-json.html), e outras várias extensões mais complexas do que essas que estamos falando.

Existe base de dados especializado em busca de dados orientados a documentos, como ElasticSearch, que são poderosos para resolver esse tipo de problema.

Antes de decidir colocar outra stack, qual o custo de ter [Índices invetidos](https://www.postgresql.org/docs/current/gin.html), ou [Árvore Balanceada](https://www.postgresql.org/docs/current/gist.html) ?

# Objetivos

1. [Testar cenário completo] Subir 1 tabela users, com colunas: id, custom_id, custom_id_type, short_custom_id, full_name.
2. [Cenário isolado com GIST] subir 1 tabela customer só com id, full_name.
3. [Cenário isolado com GIN] subir 1 tabela customer só com id, full_name.
4. Coletar métricas de tempo de execução, tamanho do banco, tamanho do índice, e custo de CPU.
5. Validar se a pequeno e médio prazo, vale a pena manter no Postgres, ao invés de inserir uma nova stack e um novo custo.

# Insights

Meu primeiro erro, foi ter mantido o tsvector do full_name e adicionado o trigram ao mesmo tempo. Só serviu para aumentar o tamanho do índice, e não trouxe nenhum benefício. (Veja na pasta archive).

![size](.github/archive.png)

Após resolver isso, eu refiz o benchmark.

O Objetivo da busca, aparentemente é o mesmo. Provavelmente o tsvector seria mais útil em full text search, mas calcular similaridade no meu caso, é mais importante do que buscar palavras exatas para o caso do full_name. (It is, what it is).

![size](.github/search.png)


Eu fiz todo o processo com 1.000, 10.000, 100.000 e 1.000.000 de registros.

Eu vou desconsiderar o 1 milhão, porque se eu tiver gargalo com mais de 50 mil registros, eu vou ter dinheiro suficiente para investir em uma nova stack, e não vou me preocupar com isso.

Então, de 1.000 a 100.000 os dados e os índices não cresceram proporcionalmente. Por exemplo, com 1K, os índices eram 7x maior que o tamanho da tabela, e com 10K, os índices eram quase 5x maior que o tamanho da tabela. Com 100K, os índices já eram só 2x maior que o tamanho da tabela.

![size](.github/share.png)

# Gist vs Gin

Aqui precisamos ser pragmático. Por que se você só olha pra um gráfico desses, você pode tomar decisão errada.

![size](.github/gin-gist.png)

## Que tradeoff você quer fazer? 

Se você tem muita leitura, e pouca escrita (raramente vamos trocar o full_name, certo ?), então o que faz sentido é o GIN.

Agora, se você vai ter escrita intensa (não é o meu caso), ou dados que não são tão estáticos (tipo geometria, range, etc), então o GIST é mais interessante.

E isso é interessante, por que o GIN depende de conseguir enumerar um conjunto de chaves a partir do valor, então nomes, textos, são mais fáceis de enumerar.

Agora tenta fazer isso com [2024-01-01, 2024-06-30], ou 'BOX(1 1, 2 2)', ou 'RANGE(1, 10)'... puffs, esquece.

![size](.github/gin-gist-sample.png)

Um exemplo como Gist resolve melhor esse use case:

![size](.github/simulation.png)


# Conclusão

A médio prazo, vale a pena manter no Postgres, ao invés de inserir uma nova stack e um novo custo.

Abraços, e don't over think it.