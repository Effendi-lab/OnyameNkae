import os

# Change to the project root
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

# 1. Arabic Hidden Words
with open('assets/data/krobo_hidden_words_arabic.json', 'r', encoding='utf-8') as f:
    content = f.read()
content = content.replace(
    'Kɔkɔmi Munyuhi - Ngɛ Alabiki Gbi Mi',
    'Kɔkɔmi Munyuhi - Blɔhe Kake: Ngɛ Ngɛ Alabiki Gbi Mi'
)
with open('assets/data/krobo_hidden_words_arabic.json', 'w', encoding='utf-8') as f:
    f.write(content)
print("Updated krobo_hidden_words_arabic.json")

# 2. Persian Hidden Words
with open('assets/data/krobo_persian_hidden_words.json', 'r', encoding='utf-8') as f:
    content = f.read()
content = content.replace(
    'Kɔkɔmi Munyuhi - Kɛ Je Persian Gbi Mi',
    'Kɔkɔmi Munyuhi - Ɛnyɔne Kɛ Je Persian Gbi Mi'
)
with open('assets/data/krobo_persian_hidden_words.json', 'w', encoding='utf-8') as f:
    f.write(content)
print("Updated krobo_persian_hidden_words.json")
