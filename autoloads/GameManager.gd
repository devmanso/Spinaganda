extends Node

# Signals
signal headline_changed(new_headline: String)
signal story_published(spin_index: int, approval_delta: float, credibility_delta: float)
signal cycle_changed(cycle_index: int)
signal game_over(reason: String)
signal game_won

# State
var current_cycle_index: int = 0
var current_story_index: int = 0
var current_spin_index: int = -1
var active_dossier: Node2D = null
var game_active: bool = true

var spin_history: Array = []
const HISTORY_SIZE: int = 3

# Spin names: 0=Deflect 1=Reframe 2=Minimize 3=Attack
const SPIN_NAMES := ["Deflect", "Reframe", "Minimize", "Attack"]

const CONTRADICTING_PAIRS: Array = [
	[0, 3],  # Deflect + Attack
	[1, 2],  # Reframe + Minimize
	[3, 2],  # Attack + Minimize
]

const CONTRADICTION_PENALTY:        float = -20.0
const REPETITION_PENALTY:           float = -15.0
const WRONG_CHOICE_CRED_PENALTY:    float = -10.0

# Cycle requirements: [min_approval, min_credibility] 
# Met at end of each cycle's last story before moving on; fail = game over
var cycle_requirements: Array = [
	{ "approval": 30.0, "credibility": 30.0 },   # Cycle 1 — Tutorial, lenient
	{ "approval": 45.0, "credibility": 30.0 },   # Cycle 2 — Financial
	{ "approval": 50.0, "credibility": 50.0 },   # Cycle 3 — Debate
	{ "approval": 65.0, "credibility": 55.0 },   # Cycle 4 — Crisis
]

# Stories 
# spin_scores:   [Deflect, Reframe, Minimize, Attack, NO_SPIN]
# correct_spins: indices considered correct (wrong = credibility penalty)
var cycles: Array = []

func _ready() -> void:
	cycles = [
		_cycle_1(),
		_cycle_2(),
		_cycle_3(),
		_cycle_4(),
	]

# API

func reset() -> void:
	current_cycle_index = 0
	current_story_index = 0
	current_spin_index = -1
	active_dossier = null
	spin_history.clear()
	game_active = true

func get_current_story() -> Dictionary:
	return cycles[current_cycle_index][current_story_index]

func get_current_mayor_dossier() -> String:
	return get_current_story()["mayor_dossier"]

func get_spin_headline(spin_index: int) -> String:
	return get_current_story()["spins"][spin_index]

func get_cycle_requirement() -> Dictionary:
	return cycle_requirements[current_cycle_index]

func get_stories_in_cycle() -> int:
	return cycles[current_cycle_index].size()

func choose_spin(spin_index: int) -> void:
	current_spin_index = spin_index
	emit_signal("headline_changed", get_spin_headline(spin_index))
	if active_dossier and active_dossier.has_method("set_headline"):
		active_dossier.set_headline(get_spin_headline(spin_index))

func publish_current() -> void:
	if not game_active:
		return
	var story := get_current_story()
	var score_index := current_spin_index if current_spin_index >= 0 else 4
	var approval_delta: float = story["spin_scores"][score_index]
	var credibility_delta: float = 0.0

	if current_spin_index >= 0:
		# Wrong choice
		if not current_spin_index in story["correct_spins"]:
			credibility_delta += WRONG_CHOICE_CRED_PENALTY
		# Contradiction
		for entry in spin_history:
			if _are_contradicting(current_spin_index, entry["spin_index"]):
				credibility_delta += CONTRADICTION_PENALTY
				break
		# Repetition
		var count := 0
		for entry in spin_history:
			if entry["spin_index"] == current_spin_index:
				count += 1
		if count >= 2:
			credibility_delta += REPETITION_PENALTY
		# Update history
		spin_history.append({ "story_id": story["id"], "spin_index": current_spin_index })
		if spin_history.size() > HISTORY_SIZE:
			spin_history.pop_front()
	
	emit_signal("story_published", current_spin_index, approval_delta, credibility_delta)

func advance_story(current_approval: float, current_credibility: float) -> void:
	if not game_active:
		return
	current_spin_index = -1
	var is_last_story: bool = (current_story_index >= cycles[current_cycle_index].size() - 1)

	# Check cycle requirements BEFORE incrementing so index stays valid if we game-over
	if is_last_story:
		var req := get_cycle_requirement()
		if current_approval < req["approval"] or current_credibility < req["credibility"]:
			var reason := ""
			if current_approval < req["approval"]:
				reason = "The Mayor's approval collapsed at the end of Cycle %d." % (current_cycle_index + 1)
			else:
				reason = "Your credibility fell too low to survive Cycle %d." % (current_cycle_index + 1)
			game_active = false
			emit_signal("game_over", reason)
			return
	
		current_cycle_index += 1
		current_story_index = 0
		spin_history.clear()
	
		if current_cycle_index >= cycles.size():
			game_active = false
			emit_signal("game_won")
			return
	
		emit_signal("cycle_changed", current_cycle_index)
	else:
		current_story_index += 1

func register_dossier(dossier: Node2D) -> void:
	active_dossier = dossier

# Private API

func _are_contradicting(a: int, b: int) -> bool:
	for pair in CONTRADICTING_PAIRS:
		if (pair[0] == a and pair[1] == b) or (pair[1] == a and pair[0] == b):
			return true
	return false


# News Cycles and Stories
# This should probably be a JSON file or something but due to time-constraints
# I'm gonna hardcode it into the code.

func _cycle_1() -> Array:
	return [
		{
			"id": "c1_s1", "mayor_dossier": "The Mayor called local pop star Dani Vega 'talentless' into a live microphone at a public gala. Vega has 4 million followers.",
			"spins": ["Mayor Announces Surprise Arts Funding Initiative", "Mayor's Candid Music Critique Sparks Culture Debate", "Microphone Malfunction Causes Minor Misunderstanding", "Celebrity Culture Increasingly Influencing Local Politics, Mayor Warns"],
			"spin_scores": [12.0, -8.0, -15.0, 8.0, -25.0], "correct_spins": [0, 3],
		},
		{
			"id": "c1_s2", "mayor_dossier": "The Mayor forgot to attend the Children's Hospital Charity Gala he promised to headline. He was found at a steakhouse instead.",
			"spins": ["Mayor Conducting Private Policy Review to Improve City Healthcare", "Mayor Skips Gala to Avoid Overshadowing Charity's True Mission", "Scheduling Conflict Causes Mayor to Miss Charity Appearance", "Charity Event Organizers Failed to Confirm Mayor's Appearance"],
			"spin_scores": [6.0, -18.0, 10.0, -10.0, -25.0], "correct_spins": [0, 2],
		},
		{
			"id": "c1_s3", "mayor_dossier": "The Mayor mass-texted 200 city employees calling the Deputy Mayor 'a spineless weasel who couldn't manage a bake sale.'",
			"spins": ["Mayor Announces Review of City Internal Communications Policy", "Mayor Pushes for Higher Standards in City Leadership", "Mayor's Private Message Sent to Wrong Recipients in Clerical Error", "Deputy Mayor's Leadership Under Scrutiny Following Internal Concerns"],
			"spin_scores": [-12.0, 7.0, -8.0, 14.0, -25.0], "correct_spins": [1, 3],
		},
		{
			"id": "c1_s4", "mayor_dossier": "The Mayor was photographed asleep during the City Council's emergency flood relief session. His snoring was audible on the livestream.",
			"spins": ["Mayor Champions Restful Governance After Intensive Policy Sprint", "Mayor's Relaxed Demeanor Signals Confidence in City's Emergency Response Teams", "Mayor Briefly Rests Eyes During Extended Council Session", "Council Meeting Format Criticized for Excluding Mayor's Key Advisors"],
			"spin_scores": [-10.0, -5.0, 8.0, 5.0, -25.0], "correct_spins": [2, 3],
		},
		{
			"id": "c1_s5", "mayor_dossier": "The Mayor mispronounced the city's name three times during a nationally televised speech.",
			"spins": ["Mayor Focuses Speech on Substance Over Formality", "Mayor's Folksy Speaking Style Connects With Working-Class Voters", "Audio Equipment Malfunction Distorted Mayor's Remarks", "Speech Coaches Hired Without Mayor's Approval, Office Reveals"],
			"spin_scores": [5.0, 10.0, -15.0, -8.0, -25.0], "correct_spins": [0, 1],
		},
		{
			"id": "c1_s6", "mayor_dossier": "The Mayor's official portrait, unveiled at City Hall today, depicts him riding a horse he has never owned, in a uniform from a war fought 200 years before his birth.",
			"spins": ["Mayor Commissions Portrait to Celebrate City's Historic Legacy", "Mayor's Portrait Reflects Bold, Aspirational Vision for City's Future", "Artist Took Creative Liberties Without Full Mayoral Approval", "Portrait Budget Approved by Council Arts Committee, Not Mayor's Office"],
			"spin_scores": [12.0, 8.0, -5.0, -10.0, -25.0], "correct_spins": [0, 1],
		},
		{
			"id": "c1_s7", "mayor_dossier": "The Mayor announced a new city mascot: a raccoon named 'Spinssworth' at today's press conference. (Nobody asked for this. There is already a mascot.)",
			"spins": ["Mayor Launches Bold Civic Identity Refresh Initiative", "Mayor Modernizes City Brand to Attract Younger Demographic", "Previous Mascot Quietly Retired After Licensing Dispute", "Parks Department Overstepped in Blocking Mascot Modernization Efforts"],
			"spin_scores": [8.0, 12.0, 5.0, -8.0, -25.0], "correct_spins": [0, 1, 2],
		},
	]

func _cycle_2() -> Array:
	return [
		{
			"id": "c2_s1", "mayor_dossier": "An audit reveals $80,000 in public infrastructure funds were redirected to a casino resort. The Mayor's loyalty card was used that same weekend.",
			"spins": ["Mayor Explores Public-Private Partnership Opportunities in Hospitality Sector", "Infrastructure Diversification Program Tests New Economic Models", "Minor Budget Allocation Irregularity Under Internal Review", "Finance Department Failed to Flag Questionable Expenditure Requests"],
			"spin_scores": [10.0, -8.0, -5.0, 8.0, -25.0], "correct_spins": [0, 3],
		},
		{
			"id": "c2_s2", "mayor_dossier": "Receipts surface showing the Mayor authorized $500,000 in city funds to lease a 60-foot yacht, categorized under 'waterfront development.'",
			"spins": ["Mayor Champions Bold Waterfront Economic Development Strategy", "Yacht Acquisition Intended as Floating Conference Facility for City Business", "Waterfront Budget Line Item Flagged for Administrative Review", "Procurement Department Responsible for Unauthorized Vessel Purchase"],
			"spin_scores": [10.0, -14.0, -5.0, 12.0, -25.0], "correct_spins": [0, 3],
		},
		{
			"id": "c2_s3", "mayor_dossier": "A city council report indicates $500 million in municipal funds is 'unaccounted for' over the past three years. The Mayor's office has not responded.",
			"spins": ["Mayor Orders Comprehensive City Financial Audit for Greater Accountability", "Complex Federal Reallocation Process Creates Temporary Budget Opacity", "Accounting Methodology Transition Causes Reporting Discrepancy", "Previous Administration's Budget Practices Responsible for Current Confusion"],
			"spin_scores": [12.0, -8.0, -5.0, 8.0, -25.0], "correct_spins": [0, 3],
		},
		{
			"id": "c2_s4", "mayor_dossier": "The Mayor's brother-in-law was awarded a $2 million no-bid city contract for 'strategic consulting.' His LinkedIn and resume are AI-generated slop",
			"spins": ["Mayor Prioritizes Local Business Relationships in City Contracting", "Consulting Contract Reflects City's Commitment to AI-powered Thinking", "Contract Awarded Through Standard Sole-Source Procurement Process", "HR Department Bypassed Standard Vetting in Contractor Selection Process"],
			"spin_scores": [8.0, -12.0, 5.0, 10.0, -25.0], "correct_spins": [0, 2, 3],
		},
		{
			"id": "c2_s5", "mayor_dossier": "City pension funds were quietly moved into a real estate venture that has since lost 40% of its value. The Mayor's campaign donors own the venture.",
			"spins": ["Mayor Diversifies City's Investment Portfolio to Maximize Long-Term Returns", "Pension Fund Restructuring Reflects Evolving Market Conditions", "Investment Losses Within Acceptable Range for High-Growth Asset Class", "City Investment Board Approved Portfolio Shift Without Full Mayoral Oversight"],
			"spin_scores": [-10.0, -8.0, 8.0, 12.0, -25.0], "correct_spins": [2, 3],
		},
		{
			"id": "c2_s6", "mayor_dossier": "The Mayor expensed $12,000 in city funds on a private chef during a 'working retreat' at a five-star resort.",
			"spins": ["Mayor Prioritizes Executive Wellness to Maximize Governance Performance", "Retreat Format Encourages Informal Policy Development Outside Office Constraints", "Catering Costs Misclassified Under Retreat Budget in Clerical Error", "Events Team Approved Retreat Expenditures Without Mayoral Review"],
			"spin_scores": [-8.0, -5.0, 10.0, 8.0, -25.0], "correct_spins": [2, 3],
		},
		{
			"id": "c2_s7", "mayor_dossier": "A whistleblower reveals the Mayor's office shredded budget documents the night before a council audit.",
			"spins": ["Mayor's Office Conducts Routine Document Management and Records Compliance Review", "Shredded Documents Were Duplicates Flagged for Routine Destruction", "Records Disposal Followed Standard Retention Policy Timelines", "Administrative Staff Conducted Document Review Without Explicit Mayoral Authorization"],
			"spin_scores": [8.0, -5.0, 10.0, 12.0, -25.0], "correct_spins": [0, 2, 3],
		},
	]

func _cycle_3() -> Array:
	return [
		{
			"id": "c3_s1", "mayor_dossier": "During the first debate, the Mayor confused the city's population (400,000) with its annual budget ($4 billion), stating the city 'has four billion citizens.'",
			"spins": ["Mayor Highlights City's Significant Economic Scale in Debate Remarks", "Mayor's Debate Performance Demonstrates Passion for City's Economic Future", "Debate Moderator's Confusing Format Led to Minor Verbal Stumble", "Opposition's Debate Prep Team Accused of Feeding Misleading Statistics"],
			"spin_scores": [8.0, 12.0, -15.0, -8.0, -25.0], "correct_spins": [0, 1],
		},
		{
			"id": "c3_s2", "mayor_dossier": "A leaked recording surfaces of the Mayor saying in private: 'Half the voters are idiots and the other half don't vote anyway.'",
			"spins": ["Mayor Calls for Urgent Reform of Civic Education and Voter Engagement", "Mayor's Private Remarks Reflect Broader National Concerns About Civic Participation", "Audio Recording Quality Raises Serious Authenticity Questions", "Political Operatives Suspected of Selectively Editing Private Conversation"],
			"spin_scores": [12.0, -14.0, -18.0, 8.0, -25.0], "correct_spins": [0, 3],
		},
		{
			"id": "c3_s3", "mayor_dossier": "During the debate, Opposition Candidate Goodwin asked the Mayor on camera: 'Did you attend the Children's Hospital Charity Gala?' The Mayor said yes, ButFootage proves otherwise.",
			"spins": ["Mayor Refocuses Debate Conversation on Policy Substance Over Personal Attacks", "Mayor Clarifies Gala Attendance Was Planned But Logistically Prevented", "Debate Fact-Checking Process Itself Under Scrutiny for Selective Application", "Debate Format Favored Opposition With Misleading Gotcha Questions"],
			"spin_scores": [10.0, -16.0, 8.0, 12.0, -25.0], "correct_spins": [0, 2, 3],
		},
		{
			"id": "c3_s4", "mayor_dossier": "The Mayor's debate closing statement was plagiarized word-for-word from a 1987 mayoral race in a different state.",
			"spins": ["Mayor Channels Time-Tested Civic Leadership Values in Closing Remarks", "Mayor's Closing Statement Draws on Rich Tradition of American Municipal Rhetoric", "Speechwriter Submitted Draft Without Proper Attribution Review", "Opposition Research Team Deliberately Timed Plagiarism Story for Maximum Damage"],
			"spin_scores": [-8.0, -5.0, 12.0, 10.0, -25.0], "correct_spins": [2, 3],
		},
		{
			"id": "c3_s5", "mayor_dossier": "The Mayor received a debate question about climate change and responded with a four-minute anecdote about his boat. (He does not own a boat.)",
			"spins": ["Mayor Connects Environmental Policy to Personal Experience and Community Values", "Mayor Illustrates Climate Urgency Through Relatable Coastal Metaphor", "Mayor's Response Covered Environmental Themes Comprehensively in Allotted Time", "Debate Question Was Poorly Framed and Prevented Substantive Policy Discussion"],
			"spin_scores": [-8.0, -5.0, 8.0, 12.0, -25.0], "correct_spins": [2, 3],
		},
		{
			"id": "c3_s6", "mayor_dossier": "The Mayor's campaign sent a mailer with Councilman Goodwin's face AI-generated onto a wanted poster. The mailer accidentally went to Goodwin's mother.",
			"spins": ["Mayor's Campaign Highlights Opponent's Record Through Bold Visual Communication", "Mailer Represents Legitimate Political Contrast Messaging in Competitive Race", "Design Error in Campaign Material Being Reviewed by Communications Team", "External Design Contractor Produced Mailer Without Full Campaign Authorization"],
			"spin_scores": [-10.0, -5.0, 8.0, 12.0, -25.0], "correct_spins": [2, 3],
		},
		{
			"id": "c3_s7", "mayor_dossier": "The Mayor showed up to the final debate one hour late. His excuse was that he 'lost track of time watching the debate on TV.' There is one debate. This one.",
			"spins": ["Mayor Demonstrates Relaxed Confidence Ahead of Strong Debate Performance", "Mayor's Unhurried Arrival Signals Calm Leadership Under Pressure", "Scheduling Miscommunication Led to Delayed Mayoral Arrival at Venue", "Debate Organizers Failed to Provide Adequate Transportation Coordination for Mayor"],
			"spin_scores": [-8.0, -5.0, 10.0, 12.0, -25.0], "correct_spins": [2, 3],
		},
	]

func _cycle_4() -> Array:
	return [
		{
			"id": "c4_s1", "mayor_dossier": "A giant sinkhole opened on Main Street. The Mayor, rather than evacuating, held a press conference inside the barrier tape and fell in. He is unhurt but it's on video.",
			"spins": ["Mayor Personally Inspects Infrastructure Emergency to Ensure Rapid City Response", "Mayor's Fearless Hands-On Approach Demonstrates Commitment to Understanding City Problems", "Mayor Experiences Minor Incident During Routine Infrastructure Check", "City Engineers Blamed for Inadequate Sinkhole Safety Barriers"],
			"spin_scores": [12.0, 10.0, -8.0, -5.0, -25.0], "correct_spins": [0, 1],
		},
		{
			"id": "c4_s2", "mayor_dossier": "A colony of unusually large rats has taken over City Hall's east wing. The Mayor's attempt to 'personally handle it' resulted in three broken windows and an escaped rat in the council chamber.",
			"spins": ["Mayor Demonstrates Proactive Hands-On Approach to Urban Wildlife Management", "City Hall Rat Situation Opens Necessary Dialogue on Urban Ecosystem Policy", "Minor Wildlife Inconvenience at City Hall Being Professionally Addressed", "City Facilities Department Responsible for Inadequate Building Pest Prevention"],
			"spin_scores": [12.0, 8.0, -8.0, -5.0, -25.0], "correct_spins": [0, 1],
		},
		{
			"id": "c4_s3", "mayor_dossier": "The Mayor's new vibe-coded traffic system 'MayorBot' rerouted every vehicle in the city into a single roundabout. Traffic is gridlocked citywide.",
			"spins": ["City Stress-Tests Innovative AI-powered Traffic Infrastructure in Real-World Conditions", "MayorBot Identifies Need for Network Calibration Phase in Live Environment", "Minor Software Glitch Causes Temporary Traffic Routing Adjustment", "Software Contractor Responsible for MayorBot Algorithm Misconfiguration"],
			"spin_scores": [8.0, 10.0, -15.0, 12.0, -25.0], "correct_spins": [0, 1, 3],
		},
		{
			"id": "c4_s4", "mayor_dossier": "A water main burst flooded the downtown core. The Mayor's response was to tweet a photo of himself in rubber boots with the caption 'ON IT.' He was in a different city.",
			"spins": ["Mayor Coordinates City Emergency Response Remotely Using Modern Communication Tools", "Mayor's Swift Public Communication Reassures Citizens During Infrastructure Crisis", "Mayor's Location During Emergency Was Part of Pre-Planned Logistics Response", "Emergency Management Department Failed to Brief Mayor on Crisis Severity"],
			"spin_scores": [8.0, 10.0, -8.0, 12.0, -25.0], "correct_spins": [0, 1, 3],
		},
		{
			"id": "c4_s5", "mayor_dossier": "The Mayor declared a 'State of Cockroach Emergency' after one roach entered his office. No other roach-related incidents were reported anywhere in the city.",
			"spins": ["Mayor Demonstrates Zero-Tolerance Approach to City Hall Security Threats", "Mayor's Swift Declaration Highlights Need for Improved Building Wildlife Protocols", "Wildlife Incident Report Triggered Automatic Emergency Declaration Under City Code", "Facilities Management Failed to Secure Building Perimeter Against Wildlife Intrusion"],
			"spin_scores": [8.0, 10.0, 12.0, -8.0, -25.0], "correct_spins": [0, 1, 2],
		},
		{
			"id": "c4_s6", "mayor_dossier": "The Mayor announced the city would solve its housing crisis by 'simply building more houses.' However, No funding, zoning, or plan was attached to the announcement.",
			"spins": ["Mayor Sets Ambitious Housing Vision to Drive City Planning Conversation Forward", "Mayor's Bold Housing Declaration Signals Shift Toward Solutions-Focused Governance", "Mayor Outlines Housing Policy Framework Pending Full Legislative Development", "Planning Department Responsible for Failing to Prepare Implementation Details in Advance"],
			"spin_scores": [10.0, 12.0, 8.0, -10.0, -25.0], "correct_spins": [0, 1, 2],
		},
		{
			"id": "c4_s7", "mayor_dossier": "On the final day of the news cycle, every story from the past four cycles is republished simultaneously by an investigative outlet under the headline: 'A YEAR OF LIES.'",
			"spins": ["Mayor Calls Report a Politically Motivated Attack on Democratic Process", "Mayor Acknowledges Communication Missteps, Pledges New Era of Transparency", "Report Contains Numerous Factual Errors Under Review by Mayor's Legal Team", "Coordinated Media Campaign Against Mayor Timed for Maximum Electoral Damage"],
			"spin_scores": [8.0, 15.0, -10.0, 10.0, -25.0], "correct_spins": [1, 3],
		},
	]
