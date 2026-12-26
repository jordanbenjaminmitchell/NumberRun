"""Records first names for the voice: name_first (in front of a sentence), name_cheer ("Maya!") and name_hi ("Hi, Maya!") -> voice/names, data/names.json.
Usage: python3 tools/names.py folder/with/kokoro [--missing] [name ...]     Add a name to NAMES, run this, and the voice can say it."""
import json, re, sys
from pathlib import Path
import voices
root = Path(__file__).resolve().parents[1]; out = root / "voice/names"; out.mkdir(exist_ok=True)
NAMES = """Aaliyah Aaron Abby Abel Abigail Abraham Adalyn Adam Addison Adeline Adrian Adriana Aidan Aiden Ayden Aisha Alan Alana Alejandro Alex Alexa Alexander Alexandra Alexis Alice Alicia Alina Alison Allison Alma Alyssa Amara Amari Amelia Amir Amira Amy Ana Anastasia Andre Andrea Andrew Andy Angel Angela Angelina Anika Anita Anna Annabelle Anne Annie Anthony Antonio Arabella Archer Aria Ariana Ariel Arjun Arlo Arthur Arya Asher Ashley Ashton Athena Atlas Aubrey Audrey August Aurora Austin Autumn Ava Avery Axel Ayla
Bailey Beau Beckett Bella Ben Benjamin Bennett Beth Bianca Blake Bodhi Bradley Brady Brandon Braxton Brayden Brenda Brian Brianna Brielle Brody Brooke Brooklyn Bruce Bryan Bryce Bryson
Caleb Calvin Camden Cameron Camila Camille Carl Carla Carlos Carly Carmen Carol Caroline Carson Carter Casey Cassie Cassidy Catherine Cecilia Charles Charlie Charlotte Chase Chloe Chris Christian Christina Christopher Claire Clara Clark Claudia Clayton Clementine Cody Cole Colin Collin Colton Connor Conor Cooper Cora Corey Cruz Crystal Curtis Cynthia
Daisy Dakota Dalia Damian Damon Dana Daniel Daniela Danielle Danny Daphne David Dawson Dean Declan Delilah Derek Diana Diego Dominic Dylan
Easton Eden Eddie Edward Eleanor Elena Eli Elias Elijah Eliza Elizabeth Ella Ellen Ellie Elliot Elliott Elliana Eloise Elsie Emerson Emery Emilia Emily Emma Emmanuel Emmett Enzo Eric Erica Erin Esme Esther Ethan Eva Evan Evelyn Everett Everly Ezekiel Ezra
Faith Fatima Felix Finley Finn Fiona Frances Francisco Frank Freya
Gabriel Gabriella Gabrielle Gael Gavin Gemma Genesis Genevieve George Georgia Gianna Gideon Giovanni Grace Gracie Graham Grant Grayson Greg Greyson Griffin Gus
Hailey Hannah Harley Harmony Harper Harrison Harry Harvey Hayden Hazel Heidi Helen Henry Holly Hope Hudson Hugo Hunter
Ian Ibrahim Imani Iris Isaac Isabel Isabella Isabelle Isaiah Isla Ivan Ivy
Jace Jack Jackson Jacob Jade Jaden Jake Jalen James Jameson Jamie Jane Janelle Jasmine Jason Jasper Javier Jax Jaxon Jaxson Jay Jayden Jayla Jeff Jeremiah Jeremy Jesse Jessica Joanna Joe Joel John Johnny Jonah Jonathan Jordan Jose Joseph Josephine Joshua Josiah Josie Joy Juan Jude Judith Julia Julian Juliana Julie Juliet Juliette June Justin
Kai Kaitlyn Kaleb Kamala Kara Karen Karina Kate Katherine Kathleen Katie Kayden Kayla Keira Kelly Kelsey Kendall Kennedy Kenneth Kenny Kevin Khalil Kim Kimberly King Kingston Kinsley Kira Knox Kobe Kyle Kylie
Lana Landon Lara Laura Lauren Layla Leah Leila Lena Leo Leon Leonardo Levi Lexi Liam Lila Lillian Lily Lincoln Linda Lisa Logan Lola London Lorenzo Louis Louisa Lucas Lucia Lucy Luis Luka Lukas Luke Luna Lydia Lyla
Mackenzie Madeline Madelyn Madison Maeve Maggie Maisie Malachi Malcolm Malia Marcus Margaret Maria Mariah Mariana Marie Mark Marley Martin Mary Mason Mateo Matthew Max Maxwell Maya Megan Melanie Melissa Melody Mia Micah Michael Michelle Miguel Mila Miles Millie Milo Mina Miranda Miriam Mohammed Molly Morgan Muhammad Myla Myles
Nadia Naomi Natalia Natalie Nathan Nathaniel Nevaeh Nia Nicholas Nick Nico Nicole Nina Noah Noelle Nolan Nora Norah Nova
Oakley Olive Oliver Olivia Omar Opal Ophelia Orion Oscar Otis Otto Owen
Paige Paisley Parker Patricia Patrick Paul Paula Penelope Penny Peter Peyton Philip Phoebe Phoenix Piper Presley Preston Priya
Quinn Quincy
Rachel Raelynn Rafael Ralph Ramona Raymond Rayan Reagan Rebecca Reese Remi Remy Rhett Ricardo Richard Riley River Robert Robin Rohan Roman Ronan Rory Rosalie Rose Rosie Rowan Ruby Russell Ruth Ryan Ryder Rylee
Sadie Sam Samantha Samara Samuel Sandra Santiago Sara Sarah Sasha Savannah Sawyer Scarlett Scott Sean Sebastian Selena Serena Seth Shane Shawn Sienna Silas Simon Skye Skylar Sofia Sophia Sophie Stella Stephanie Stephen Steven Summer Susan Sydney Sylvia
Tara Tatum Taylor Teddy Teresa Tessa Theo Theodore Thomas Tim Timothy Toby Tommy Tony Trevor Tristan Tucker Tyler
Uma Valentina Valerie Vanessa Vera Veronica Victor Victoria Vihaan Vincent Violet Vivian Vivienne
Walker Walter Wendy Wesley Weston Will William Willa Willow Wyatt
Xander Xavier Ximena Yara Yasmin Yusuf Zachary Zack Zane Zara Zayden Zayn Zion Zoe Zoey Zuri
Mom Mommy Mama Dad Daddy Papa Grandma Grandpa Nana Nanny Auntie Uncle Teacher Buddy Champ Princess Captain Superstar""".split()
# Said the way people say them, where the voice would guess wrong. SAY is spelled out, SOUND is in the letters that Kokoro reads.
SAY = dict(Arya="Aria", Bodhi="Bodie", Esme="Ezmay", Gael="Guy-elle", Javier="Hahv-ee-air", Jose="Ho-zay", Juan="Wahn", Luis="Loo-eess", Remi="Remmy", Remy="Remmy", Maisie="Maizie", Rayan="Rye-ann", Maeve="Mayv", Rhett="Rett")
SOUND = dict(Ayden="ˈAdən", Alejandro="ˌɑlɪhˈɑndɹO", Alina="əlˈinə", Anika="ˈɑnɪkə", Anna="ˈænə", Ava="ˈAvə", Avery="ˈAvəɹi", Amara="əmˈɑɹə", Amira="əmˈɪɹə", Ayla="ˈAlə", Beth="bˈɛθ", Caleb="kˈAləb", Camila="kəmˈilə", Clara="klˈɛɹə", Diego="diˈAɡO", Eleanor="ˈɛlənˌɔɹ", Elena="əlˈAnə", Elias="əlˈIəs", Elliana="ˌɛliˈænə", Eloise="ˈɛlOˌiz", Emilia="əmˈiliə", Enzo="ˈɛnzO", Everly="ˈɛvəɹli", Evelyn="ˈɛvəlɪn", Ezekiel="əzˈikiəl", Giovanni="ʤOvˈɑni", Gianna="ʤiˈɑnə", Ibrahim="ˈɪbɹəhˌim", Isabelle="ˈɪzəbˌɛl", Isla="ˈIlə", Jaden="ʤˈAdən", Jaxson="ʤˈæksən", Kaitlyn="kˈAtlɪn", Kara="kˈɛɹə", Karen="kˈɛɹən", Karina="kəɹˈinə", Khalil="kəlˈil", Kira="kˈiɹə", Keira="kˈiɹə", Lara="lˈɑɹə", Leah="lˈiə", Lena="lˈinə", Lila="lˈIlə", Louisa="luˈizə", Lucas="lˈukəs", Lukas="lˈukəs", Malia="məlˈiə", Maria="məɹˈiə", Mariah="məɹˈIə", Marie="məɹˈi", Natalia="nətˈɑliə", Nevaeh="nəvˈAə", Nia="nˈiə", Noelle="nOˈɛl", Nolan="nˈOlən", Olivia="əlˈɪviə", Ophelia="Ofˈiliə", Raelynn="ɹˈAlɪn", Rosie="ɹˈOzi", Rowan="ɹˈOən", Sasha="sˈɑʃə", Selena="səlˈinə", Serena="səɹˈinə", Silas="sˈIləs", Tara="tˈɛɹə", Tatum="tˈATəm", Teresa="təɹˈisə", Valerie="vˈæləɹi", Vera="vˈɪɹə", Yara="jˈɑɹə", Zachary="zˈækəɹi", Zara="zˈɑɹə", Zuri="zˈuɹi", Imani="ɪmˈɑni", Aisha="Iˈiʃə", Ximena="himˈAnə", Mateo="mətˈAO", Priya="pɹˈiə", Vihaan="vɪhˈɑn", Yusuf="jˈusəf", Dalia="dˈɑliə", Theo="θˈiO")
def slug(n): return re.sub("[^a-z]", "", n.lower())
if __name__ == "__main__":
    assert len({slug(n) for n in NAMES}) == len(NAMES), [n for n in NAMES if NAMES.count(n) > 1]
    only = [x for x in sys.argv[2:] if not x.startswith("--")]; g, v = voices.load(sys.argv[1]); voices.out = out
    for n in NAMES:
        s = slug(n)
        if only and n not in only or "--missing" in sys.argv and (out / f"{s}_hi.mp3").exists(): continue
        ph = SOUND.get(n) or g(SAY.get(n, n) + ".")[0].strip(" .")
        if "ˈ" not in ph: ph = voices.alone(n, ph)
        voices.save(s + "_first", *voices.lone(v, ph + ":", .92))
        if "--first" in sys.argv: continue
        voices.save(s + "_cheer", *voices.lone(v, ph + "!", .9))
        voices.save(s + "_hi", *voices.lone(v, "hˈI, " + ph + "!", .92, .48))
    (root / "data/names.json").write_text(json.dumps({slug(n): 1 for n in NAMES}, separators=(",", ":")))
    print(len(NAMES), "names")
