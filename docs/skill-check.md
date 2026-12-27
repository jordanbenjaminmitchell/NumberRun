# The Skill Check

Play gives hints, second tries and help after a miss. That is good for learning, but it can not say what a child can do alone. The Skill Check can.

## How a check goes

A check has three skills, and up to five questions for each one. Every question has three answers and "I don't know yet". The questions are read out loud, also when the voice is turned off, because many of them can only be heard. An answer can be changed until the arrow is tapped. Nothing tells the child if it was right, and everybody gets the same five stars at the end.

It stops asking about a skill as soon as the result is clear:

| Level | What it takes |
|---|---|
| Beginning | Two misses before two right answers |
| Developing | Two misses, after two or three right answers |
| Proficient | Four right answers, with one miss at most |
| Mastered | Proficient again, seven days or more later, with other questions |

The last result counts. A Proficient skill is ready to be confirmed after a week, and a Mastered one is looked at again after two months.

With three answers to pick from, a child who only guesses gets to Proficient about 1 time in 22, and to Mastered about 1 time in 490.

## Which skills it picks

First the ones that are ready to be confirmed, then what the child seems to know from playing, then what did not go well at least five days ago, and then new skills near the child's place on My Path. Every check has both math and reading. A grown-up can also start a check of any one skill.

The answers count as practice too, so a skill that did not go well comes back in My Path and in the garden.

## What it covers

The app follows 128 Common Core standards from kindergarten to grade 2: 69 for math and 59 for reading and language. 109 of them have ten questions each. The other 19 can not be tapped on a screen: counting out loud, writing, building shapes, and talking about a story. For those a grown-up gets a prompt, and picks Not yet, With some help, or On their own.

Each wrong answer is a mistake children really make, such as turning the digits around or taking the smaller digit from the bigger one. Its name is in the report.

## What it is not

It is a home check with a few questions for each skill, not a school test, and its questions have not been tried out on a large group of children. Some standards are wider than ten questions can show.

## For whoever changes the questions

`tools/check_bank.py` writes `data/check.json` and the list of recordings. Saved results point to a question by its number, so add new questions at the end of a standard and do not reorder the old ones.
