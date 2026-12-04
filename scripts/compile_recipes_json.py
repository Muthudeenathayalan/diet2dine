import zipfile
import xml.etree.ElementTree as ET
import os
import glob
import re
import json

def get_docx_text(path):
    try:
        with zipfile.ZipFile(path) as z:
            xml_content = z.read('word/document.xml')
            tree = ET.fromstring(xml_content)
            texts = []
            for elem in tree.iter():
                if elem.tag.endswith('}t'):
                    if elem.text:
                        texts.append(elem.text)
                elif elem.tag.endswith('}p'):
                    texts.append('\n')
            raw = ''.join(texts)
            lines = [l.strip() for l in raw.split('\n') if l.strip()]
            return '\n'.join(lines)
    except Exception as e:
        return f"ERROR: {e}"

recipe_dir = r"c:\Users\Disa V\Desktop\diet2dine\Recipes\D2D - Recipes"
docx_files = glob.glob(os.path.join(recipe_dir, "**", "*.docx"), recursive=True)

calorie_patterns = [
    re.compile(r'(\d+)\s*kcal', re.IGNORECASE),
    re.compile(r'Kcal\s*[-–:]\s*(\d+)', re.IGNORECASE),
    re.compile(r'Calories\s*[-–:]\s*(\d+)', re.IGNORECASE),
    re.compile(r'(\d+)\s*Calories', re.IGNORECASE),
]

protein_patterns = [
    re.compile(r'P\s*[-–:]\s*([\d\.]+)\s*g', re.IGNORECASE),
    re.compile(r'Protein\s*[-–:]\s*([\d\.]+)\s*g', re.IGNORECASE),
]

fat_patterns = [
    re.compile(r'F\s*[-–:]\s*([\d\.]+)\s*g', re.IGNORECASE),
    re.compile(r'Fat\s*[-–:]\s*([\d\.]+)\s*g', re.IGNORECASE),
]

carb_patterns = [
    re.compile(r'C\s*[-–:]\s*([\d\.]+)\s*g', re.IGNORECASE),
    re.compile(r'Carbs\s*[-–:]\s*([\d\.]+)\s*g', re.IGNORECASE),
    re.compile(r'Carbohydrates\s*[-–:]\s*([\d\.]+)\s*g', re.IGNORECASE),
]

fiber_patterns = [
    re.compile(r'Fib\s*[-–:]\s*([\d\.]+)\s*g', re.IGNORECASE),
    re.compile(r'Fiber\s*[-–:]\s*([\d\.]+)\s*g', re.IGNORECASE),
]

recipes = []

def slugify(text):
    text = text.lower().strip()
    text = re.sub(r'[^\w\s-]', '', text)
    text = re.sub(r'[\s_-]+', '_', text)
    return text.strip('_')

for docx_path in sorted(docx_files):
    rel_path = os.path.relpath(docx_path, recipe_dir)
    text = get_docx_text(docx_path)
    lines = [l.strip() for l in text.split('\n') if l.strip()]
    
    file_base = os.path.splitext(os.path.basename(docx_path))[0].rstrip('_')
    recipe_id = slugify(file_base)
    
    # Title extraction
    title = file_base
    if lines:
        first_line = lines[0]
        # if first line has title before parenthesis
        if '(' in first_line:
            candidate = first_line.split('(')[0].strip()
            if candidate and len(candidate) > 2:
                title = candidate
        elif len(first_line) < 60:
            title = first_line

    # Clean characters
    title = title.replace('', '-').replace('_', '').strip()

    # Macros
    cal = None
    for p in calorie_patterns:
        m = p.search(text)
        if m:
            cal = int(m.group(1))
            break
            
    prot = None
    for p in protein_patterns:
        m = p.search(text)
        if m:
            prot = float(m.group(1))
            break

    fat = None
    for p in fat_patterns:
        m = p.search(text)
        if m:
            fat = float(m.group(1))
            break

    carb = None
    for p in carb_patterns:
        m = p.search(text)
        if m:
            carb = float(m.group(1))
            break

    fib = None
    for p in fiber_patterns:
        m = p.search(text)
        if m:
            fib = float(m.group(1))
            break

    # Portion extraction
    portion = "1 serving"
    portion_m = re.search(r'\(([^)]*(?:glass|bowl|cup|g|katori|piece|plate|nos|portion|ml)[^)]*)\)', text, re.IGNORECASE)
    if portion_m:
        raw_p = portion_m.group(1)
        # extract portion before macro tokens
        portion_parts = re.split(r'[-–,]', raw_p)
        portion = portion_parts[0].strip()
        if not portion or any(x in portion.lower() for x in ['kcal', 'p -', 'f -', 'c -']):
            portion = "1 serving"
    else:
        q_m = re.search(r'Quantity\s*[-–:]\s*([^\n\r,]+)', text, re.IGNORECASE)
        if q_m:
            portion = q_m.group(1).strip()

    # Clean portion
    portion = portion.replace('', '').strip()
    if not portion:
        portion = "1 serving"

    # Ingredients & Preparation separation
    ingredients = []
    preparation = []
    current_section = None # 'ingredients' or 'prep'

    for line in lines:
        clean_l = line.replace('', '-').strip()
        if not clean_l:
            continue
        lower_l = clean_l.lower()
        
        if any(k in lower_l for k in ['ingredient', 'items needed', 'what you need']):
            current_section = 'ingredients'
            continue
        elif any(k in lower_l for k in ['preparation', 'method', 'cooking', 'instructions', 'how to make', 'how to prepare', 'step 1']):
            current_section = 'prep'
            if 'step 1' in lower_l:
                preparation.append(clean_l)
            continue

        if current_section == 'ingredients':
            if clean_l.startswith(('(1', '(2', '1 glass', '1 bowl', 'Quantity')):
                continue
            ingredients.append(clean_l)
        elif current_section == 'prep':
            preparation.append(clean_l)

    # Defaults if not explicitly caught
    if not ingredients and len(lines) > 2:
        ingredients = lines[1:5]
    if not preparation and len(lines) > 5:
        preparation = lines[5:]

    # Category and subcategory
    path_parts = rel_path.split(os.sep)
    category = path_parts[0]
    sub_category = path_parts[1] if len(path_parts) > 1 else ""
    if len(path_parts) > 2 and path_parts[2] not in ['Veg', 'Non veg']:
        sub_category += f" / {path_parts[2]}"

    is_non_veg = any(x in rel_path.lower() for x in ['non veg', 'chicken', 'goat'])
    is_egg = 'egg' in rel_path.lower() and not is_non_veg
    
    diet_type = 'Non-Veg' if is_non_veg else ('Eggetarian' if is_egg else 'Veg')

    # Meal Slot Mapping
    meal_slots = []
    cat_lower = category.lower()
    sub_lower = sub_category.lower()
    title_lower = title.lower()
    
    if any(k in cat_lower for k in ['infused', 'detox', 'smoothie']):
        meal_slots.extend(['pre_workout', 'bed_time', 'others'])
    elif 'tiffin' in cat_lower or any(k in title_lower for k in ['idli', 'dosa', 'adai', 'oats', 'idiyappam']):
        meal_slots.extend(['breakfast', 'dinner'])
    elif 'rice' in cat_lower or 'pasta' in cat_lower or any(k in title_lower for k in ['pulao', 'biriyani', 'pasta', 'khichdi']):
        meal_slots.extend(['lunch', 'dinner'])
    elif 'salad' in cat_lower or 'salad' in sub_lower:
        meal_slots.extend(['lunch', 'dinner', 'others'])
    elif 'snack' in cat_lower:
        meal_slots.extend(['others', 'pre_workout'])
    elif 'side' in cat_lower:
        meal_slots.extend(['breakfast', 'lunch', 'dinner'])
    else:
        meal_slots.extend(['lunch', 'dinner'])

    # Tags
    tags = [diet_type]
    if cal and cal < 150:
        tags.append('Low Calorie')
    if prot and prot >= 12:
        tags.append('High Protein')
    if fib and fib >= 6:
        tags.append('High Fiber')
    if 'ferment' in text.lower() or 'idli' in title_lower or 'pro' in cat_lower:
        tags.append('Gut Friendly')
    if 'cholesterol' in title_lower or 'jeera' in title_lower or 'detox' in title_lower:
        tags.append('Heart Healthy')
    if 'millet' in text.lower() or 'ragi' in title_lower:
        tags.append('Millet Superfood')

    # Assign default calorie estimate if null (e.g. detox waters = 15 kcal)
    if cal is None:
        if 'detox' in title_lower or 'water' in title_lower:
            cal = 15
            prot = 0.5
            fat = 0.2
            carb = 3.0
            fib = 1.0
        elif 'chutney' in title_lower:
            cal = 55
            prot = 2.0
            fat = 3.5
            carb = 4.5
            fib = 1.5
        elif 'salad' in title_lower:
            cal = 180
            prot = 8.0
            fat = 6.0
            carb = 22.0
            fib = 6.0
        elif 'pulao' in title_lower or 'biriyani' in title_lower:
            cal = 350
            prot = 15.0
            fat = 10.0
            carb = 50.0
            fib = 5.0
        else:
            cal = 160
            prot = 5.0
            fat = 4.0
            carb = 25.0
            fib = 3.0

    recipes.append({
        "id": recipe_id,
        "name": title,
        "category": category,
        "subCategory": sub_category,
        "dietType": diet_type,
        "calories": cal,
        "protein": prot or 0.0,
        "fat": fat or 0.0,
        "carbs": carb or 0.0,
        "fiber": fib or 0.0,
        "portion": portion,
        "mealSlots": list(set(meal_slots)),
        "ingredients": ingredients,
        "preparationSteps": preparation,
        "tags": tags,
        "filePath": rel_path
    })

output_path = r"c:\Users\Disa V\Desktop\diet2dine\assets\data\d2d_recipes.json"
os.makedirs(os.path.dirname(output_path), exist_ok=True)

with open(output_path, "w", encoding="utf-8") as f:
    json.dump({
        "version": "1.0",
        "totalRecipes": len(recipes),
        "recipes": recipes
    }, f, indent=2, ensure_ascii=False)

print(f"Successfully compiled {len(recipes)} clinical recipes into {output_path}!")
