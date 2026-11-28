---
sh: "dart format lib/features/core/<%= h.changeCase.snake(feature || name) %>/views/<%= h.changeCase.snake(name) %> lib/router test/features/<%= h.changeCase.snake(feature || name) %>"
---
