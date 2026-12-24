--!strict
-- Questions for the Quiz moment. The first answer is the right one; the client shuffles them.
export type Question = { ask: string, answers: { string } }

return {
	{ ask = "What must never go in the microwave?", answers = { "A fork", "Soup", "Peas" } },
	{ ask = "Which part is still frozen?", answers = { "The middle", "The box", "The plate" } },
	{ ask = "What does DING mean?", answers = { "Dinner", "Danger", "Doorbell" } },
	{ ask = "How do you know it is hot?", answers = { "Burnt tongue", "It told you", "Vibes" } },
	{ ask = "What goes round in there?", answers = { "The plate", "The kitchen", "You" } },
	{ ask = "What do you do with leftovers?", answers = { "Reheat them", "Frame them", "Name them" } },
	{ ask = "The box says 3 minutes. You do...", answers = { "3 minutes", "9 minutes", "The box" } },
	{ ask = "Popcorn is ready when...", answers = { "It stops popping", "It is on fire", "It says hello" } },
	{ ask = "Who ordered the pigeon?", answers = { "Nobody", "Table four", "The pigeon" } },
	{ ask = "What is the green bit?", answers = { "Basil, hopefully", "Paint", "Regret" } },
	{ ask = "Soup is...", answers = { "Wet dinner", "A sport", "A phase" } },
	{ ask = "Best seat to watch dinner from?", answers = { "Right here", "Table four", "The moon" } },
	{ ask = "Why is it beeping?", answers = { "It is done", "It is lonely", "It knows" } },
	{ ask = "What does the dial go up to?", answers = { "Past the last number", "Eleven", "Tuesday" } },
} :: { Question }
