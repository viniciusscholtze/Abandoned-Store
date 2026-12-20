--!strict
--[[
	Tarefas da noite.

	Work é o trabalho que faz a tarefa avançar; os serviços o informam ao TaskService:
	  Restock (unidades), Serve (clientes), Clean (áreas), TidyBox (caixas vazias),
	  CheckStock (conferências do estoque), Repair (energia religada),
	  Fuel (carros abastecidos), Inspect (aparelhos conferidos), Patrol (ronda pelas câmeras)
	Dois valores são calculados pelo próprio TaskService:
	  Tidy (1 enquanto a loja está em ordem) e AllTeamTasks (outras tarefas da equipe prontas)

	Meta da equipe: Goal + GoalPerPlayer por jogador presente no começo da noite.
	Reward é em dólares; a da equipe vai inteira para cada jogador ativo.
]]
export type Definition = {
	Id: string,
	Type: "Individual" | "Team",
	Name: string,
	Description: string,
	Work: string,
	Goal: number,
	GoalPerPlayer: number?,
	Reward: number,
}

local Tasks = {
	IndividualPerNight = 3,
	-- Bagunças que ainda podem existir para a loja contar como organizada.
	MaxMessesWhenTidy = 2,

	Definitions = {
		{
			Id = "RestockOwn",
			Type = "Individual",
			Name = "Repor produtos",
			Description = "Abasteça as prateleiras",
			Work = "Restock",
			Goal = 30,
			Reward = 25,
		},
		{
			Id = "ServeOwn",
			Type = "Individual",
			Name = "Atender clientes",
			Description = "Receba o pagamento no caixa",
			Work = "Serve",
			Goal = 5,
			Reward = 30,
		},
		{
			Id = "CleanOwn",
			Type = "Individual",
			Name = "Limpar áreas",
			Description = "Manchas, lixo e equipamentos",
			Work = "Clean",
			Goal = 2,
			Reward = 20,
		},
		{
			Id = "TidyBoxesOwn",
			Type = "Individual",
			Name = "Recolher caixas vazias",
			Description = "Estão largadas pela loja",
			Work = "TidyBox",
			Goal = 3,
			Reward = 20,
		},
		{
			Id = "FuelOwn",
			Type = "Individual",
			Name = "Abastecer carros",
			Description = "Vá até as bombas, lá fora",
			Work = "Fuel",
			Goal = 1,
			Reward = 35,
		},
		{
			Id = "InspectOwn",
			Type = "Individual",
			Name = "Conferir os aparelhos",
			Description = "Geladeiras, câmara fria e doca",
			Work = "Inspect",
			Goal = 3,
			Reward = 25,
		},
		{
			Id = "PatrolOwn",
			Type = "Individual",
			Name = "Ronda pelas câmeras",
			Description = "Veja as seis, na segurança",
			Work = "Patrol",
			Goal = 1,
			Reward = 20,
		},
		{
			Id = "CheckStockTeam",
			Type = "Team",
			Name = "Verificar o estoque",
			Description = "No computador do depósito",
			Work = "CheckStock",
			Goal = 1,
			Reward = 10,
		},
		{
			Id = "RestockTeam",
			Type = "Team",
			Name = "Repor produtos",
			Description = "Somando toda a equipe",
			Work = "Restock",
			Goal = 30,
			GoalPerPlayer = 20,
			Reward = 30,
		},
		{
			Id = "ServeTeam",
			Type = "Team",
			Name = "Atender clientes",
			Description = "Somando toda a equipe",
			Work = "Serve",
			Goal = 4,
			GoalPerPlayer = 3,
			Reward = 30,
		},
		{
			Id = "FuelTeam",
			Type = "Team",
			Name = "Abastecer carros",
			Description = "Somando toda a equipe",
			Work = "Fuel",
			Goal = 1,
			Reward = 30,
		},
		{
			Id = "TidyTeam",
			Type = "Team",
			Name = "Loja organizada",
			Description = "Termine com 2 bagunças ou menos",
			Work = "Tidy",
			Goal = 1,
			Reward = 20,
		},
		{
			Id = "AllTeam",
			Type = "Team",
			Name = "Concluir tudo",
			Description = "Antes do fim da noite",
			Work = "AllTeamTasks",
			Goal = 5, -- as cinco tarefas da equipe acima
			Reward = 40,
		},
	} :: { Definition },
}

return table.freeze(Tasks)
