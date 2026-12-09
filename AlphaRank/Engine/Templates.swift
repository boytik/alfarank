import Foundation

struct TemplateItem: Equatable, Sendable {
    let name: String
    var emoji: String?
}
struct RankTemplate: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let emoji: String
    let category: CategoryId
    let items: [TemplateItem]
    var estimatedDuels: Int { maxDuels(items.count) }
}

/// Bundled English source catalog; titles and item names follow docs/07-content.md.
let rankTemplates: [RankTemplate] = [
    RankTemplate(id: "pizza-toppings", title: "Pizza Toppings", emoji: "🍕", category: .food, items: [
        TemplateItem(name: "Pepperoni"),
        TemplateItem(name: "Mushrooms"),
        TemplateItem(name: "Extra cheese"),
        TemplateItem(name: "Olives"),
        TemplateItem(name: "Pineapple"),
        TemplateItem(name: "Bacon"),
        TemplateItem(name: "Jalapeños"),
        TemplateItem(name: "Basil"),
        TemplateItem(name: "Onions"),
        TemplateItem(name: "Sausage"),
        TemplateItem(name: "Spinach"),
        TemplateItem(name: "Anchovies")
    ]),
    RankTemplate(id: "ice-cream-flavors", title: "Ice Cream Flavors", emoji: "🍦", category: .food, items: [
        TemplateItem(name: "Vanilla"),
        TemplateItem(name: "Chocolate"),
        TemplateItem(name: "Strawberry"),
        TemplateItem(name: "Mint chocolate chip"),
        TemplateItem(name: "Cookie dough"),
        TemplateItem(name: "Pistachio"),
        TemplateItem(name: "Salted caramel"),
        TemplateItem(name: "Rocky road"),
        TemplateItem(name: "Butter pecan"),
        TemplateItem(name: "Mango"),
        TemplateItem(name: "Lemon"),
        TemplateItem(name: "Neapolitan")
    ]),
    RankTemplate(id: "fast-food-chains", title: "Fast Food Chains", emoji: "🍔", category: .food, items: [
        TemplateItem(name: "McDonald's"),
        TemplateItem(name: "KFC"),
        TemplateItem(name: "Burger King"),
        TemplateItem(name: "Subway"),
        TemplateItem(name: "Wendy's"),
        TemplateItem(name: "Taco Bell"),
        TemplateItem(name: "Chick-fil-A"),
        TemplateItem(name: "Domino's"),
        TemplateItem(name: "Pizza Hut"),
        TemplateItem(name: "Five Guys"),
        TemplateItem(name: "Popeyes"),
        TemplateItem(name: "Chipotle")
    ]),
    RankTemplate(id: "world-cuisines", title: "World Cuisines", emoji: "🍜", category: .food, items: [
        TemplateItem(name: "Italian", emoji: "🍝"),
        TemplateItem(name: "Japanese", emoji: "🍣"),
        TemplateItem(name: "Mexican", emoji: "🌮"),
        TemplateItem(name: "Thai", emoji: "🍜"),
        TemplateItem(name: "Indian", emoji: "🍛"),
        TemplateItem(name: "Chinese", emoji: "🥡"),
        TemplateItem(name: "French", emoji: "🥐"),
        TemplateItem(name: "Korean", emoji: "🍲"),
        TemplateItem(name: "Turkish", emoji: "🥙"),
        TemplateItem(name: "Spanish", emoji: "🥘"),
        TemplateItem(name: "Greek", emoji: "🫒"),
        TemplateItem(name: "Lebanese", emoji: "🧆")
    ]),
    RankTemplate(id: "drinks", title: "Drinks", emoji: "☕", category: .food, items: [
        TemplateItem(name: "Coffee", emoji: "☕"),
        TemplateItem(name: "Tea", emoji: "🍵"),
        TemplateItem(name: "Hot chocolate", emoji: "🍫"),
        TemplateItem(name: "Fresh juice", emoji: "🧃"),
        TemplateItem(name: "Lemonade", emoji: "🍋"),
        TemplateItem(name: "Cola", emoji: "🥤"),
        TemplateItem(name: "Smoothie", emoji: "🥤"),
        TemplateItem(name: "Water", emoji: "💧"),
        TemplateItem(name: "Milkshake", emoji: "🥛"),
        TemplateItem(name: "Matcha", emoji: "🍵"),
        TemplateItem(name: "Hot apple cider", emoji: "🍎"),
        TemplateItem(name: "Iced tea", emoji: "🧊")
    ]),
    RankTemplate(id: "halloween-candy", title: "Halloween Candy", emoji: "🎃", category: .food, items: [
        TemplateItem(name: "Snickers"),
        TemplateItem(name: "Kit Kat"),
        TemplateItem(name: "Twix"),
        TemplateItem(name: "M&M's"),
        TemplateItem(name: "Reese's Peanut Butter Cups"),
        TemplateItem(name: "Skittles"),
        TemplateItem(name: "Sour Patch Kids"),
        TemplateItem(name: "Toblerone"),
        TemplateItem(name: "Ferrero Rocher"),
        TemplateItem(name: "Gummy bears"),
        TemplateItem(name: "Candy corn"),
        TemplateItem(name: "Lollipops", emoji: "🍭")
    ]),
    RankTemplate(id: "movies-of-the-90s", title: "Movies of the 90s", emoji: "🎬", category: .movies, items: [
        TemplateItem(name: "Pulp Fiction"),
        TemplateItem(name: "The Matrix"),
        TemplateItem(name: "Titanic"),
        TemplateItem(name: "Jurassic Park"),
        TemplateItem(name: "Forrest Gump"),
        TemplateItem(name: "The Lion King"),
        TemplateItem(name: "Terminator 2"),
        TemplateItem(name: "Home Alone"),
        TemplateItem(name: "Toy Story"),
        TemplateItem(name: "Fight Club"),
        TemplateItem(name: "The Silence of the Lambs"),
        TemplateItem(name: "Groundhog Day")
    ]),
    RankTemplate(id: "holiday-movies", title: "Holiday Movies", emoji: "🎄", category: .movies, items: [
        TemplateItem(name: "Home Alone"),
        TemplateItem(name: "Elf"),
        TemplateItem(name: "Die Hard"),
        TemplateItem(name: "The Grinch"),
        TemplateItem(name: "Love Actually"),
        TemplateItem(name: "It's a Wonderful Life"),
        TemplateItem(name: "The Polar Express"),
        TemplateItem(name: "Miracle on 34th Street"),
        TemplateItem(name: "Bad Santa"),
        TemplateItem(name: "The Nightmare Before Christmas"),
        TemplateItem(name: "Gremlins"),
        TemplateItem(name: "Jingle All the Way")
    ]),
    RankTemplate(id: "binge-worthy-tv-shows", title: "Binge-worthy TV Shows", emoji: "📺", category: .movies, items: [
        TemplateItem(name: "Breaking Bad"),
        TemplateItem(name: "The Wire"),
        TemplateItem(name: "The Sopranos"),
        TemplateItem(name: "Game of Thrones"),
        TemplateItem(name: "Stranger Things"),
        TemplateItem(name: "Friends"),
        TemplateItem(name: "The Office"),
        TemplateItem(name: "Fleabag"),
        TemplateItem(name: "Chernobyl"),
        TemplateItem(name: "Succession"),
        TemplateItem(name: "Black Mirror"),
        TemplateItem(name: "Severance")
    ]),
    RankTemplate(id: "superheroes", title: "Superheroes", emoji: "🦸", category: .movies, items: [
        TemplateItem(name: "Spider-Man"),
        TemplateItem(name: "Batman"),
        TemplateItem(name: "Superman"),
        TemplateItem(name: "Wonder Woman"),
        TemplateItem(name: "Iron Man"),
        TemplateItem(name: "Thor"),
        TemplateItem(name: "Hulk"),
        TemplateItem(name: "Black Panther"),
        TemplateItem(name: "Captain America"),
        TemplateItem(name: "Deadpool"),
        TemplateItem(name: "Wolverine"),
        TemplateItem(name: "Doctor Strange")
    ]),
    RankTemplate(id: "music-genres", title: "Music Genres", emoji: "🎤", category: .music, items: [
        TemplateItem(name: "Pop"),
        TemplateItem(name: "Rock"),
        TemplateItem(name: "Hip-hop"),
        TemplateItem(name: "Jazz"),
        TemplateItem(name: "Classical"),
        TemplateItem(name: "Electronic"),
        TemplateItem(name: "R&B"),
        TemplateItem(name: "Country"),
        TemplateItem(name: "Reggae"),
        TemplateItem(name: "Metal"),
        TemplateItem(name: "Soul"),
        TemplateItem(name: "Punk")
    ]),
    RankTemplate(id: "football-legends", title: "Football Legends", emoji: "⚽", category: .sports, items: [
        TemplateItem(name: "Lionel Messi"),
        TemplateItem(name: "Cristiano Ronaldo"),
        TemplateItem(name: "Pelé"),
        TemplateItem(name: "Diego Maradona"),
        TemplateItem(name: "Zinedine Zidane"),
        TemplateItem(name: "Ronaldinho"),
        TemplateItem(name: "Ronaldo Nazário"),
        TemplateItem(name: "Kylian Mbappé"),
        TemplateItem(name: "Johan Cruyff"),
        TemplateItem(name: "Franz Beckenbauer"),
        TemplateItem(name: "Andrés Iniesta"),
        TemplateItem(name: "Luka Modrić")
    ]),
    RankTemplate(id: "nba-all-time-greats", title: "NBA All-Time Greats", emoji: "🏀", category: .sports, items: [
        TemplateItem(name: "Michael Jordan"),
        TemplateItem(name: "LeBron James"),
        TemplateItem(name: "Kobe Bryant"),
        TemplateItem(name: "Kareem Abdul-Jabbar"),
        TemplateItem(name: "Magic Johnson"),
        TemplateItem(name: "Larry Bird"),
        TemplateItem(name: "Tim Duncan"),
        TemplateItem(name: "Shaquille O'Neal"),
        TemplateItem(name: "Stephen Curry"),
        TemplateItem(name: "Kevin Durant"),
        TemplateItem(name: "Bill Russell"),
        TemplateItem(name: "Wilt Chamberlain")
    ]),
    RankTemplate(id: "video-game-classics", title: "Video Game Classics", emoji: "🎮", category: .games, items: [
        TemplateItem(name: "Tetris"),
        TemplateItem(name: "Minecraft"),
        TemplateItem(name: "The Legend of Zelda: Breath of the Wild"),
        TemplateItem(name: "Super Mario 64"),
        TemplateItem(name: "The Witcher 3"),
        TemplateItem(name: "Dark Souls"),
        TemplateItem(name: "Portal"),
        TemplateItem(name: "Half-Life 2"),
        TemplateItem(name: "Pac-Man"),
        TemplateItem(name: "GTA V"),
        TemplateItem(name: "Elden Ring"),
        TemplateItem(name: "Doom")
    ]),
    RankTemplate(id: "dog-breeds", title: "Dog Breeds", emoji: "🐶", category: .animals, items: [
        TemplateItem(name: "Labrador"),
        TemplateItem(name: "Golden Retriever"),
        TemplateItem(name: "German Shepherd"),
        TemplateItem(name: "French Bulldog"),
        TemplateItem(name: "Beagle"),
        TemplateItem(name: "Poodle"),
        TemplateItem(name: "Corgi"),
        TemplateItem(name: "Husky"),
        TemplateItem(name: "Dachshund"),
        TemplateItem(name: "Border Collie"),
        TemplateItem(name: "Boxer"),
        TemplateItem(name: "Chihuahua")
    ]),
    RankTemplate(id: "dream-destinations", title: "Dream Destinations", emoji: "🌴", category: .travel, items: [
        TemplateItem(name: "Japan", emoji: "🗻"),
        TemplateItem(name: "Italy", emoji: "🍕"),
        TemplateItem(name: "Iceland", emoji: "🌋"),
        TemplateItem(name: "New Zealand", emoji: "🏔️"),
        TemplateItem(name: "Thailand", emoji: "🏝️"),
        TemplateItem(name: "Greece", emoji: "🏛️"),
        TemplateItem(name: "Brazil", emoji: "🌴"),
        TemplateItem(name: "Canada", emoji: "🍁"),
        TemplateItem(name: "Morocco", emoji: "🐪"),
        TemplateItem(name: "Australia", emoji: "🦘"),
        TemplateItem(name: "Switzerland", emoji: "⛰️"),
        TemplateItem(name: "Mexico", emoji: "🏖️")
    ]),
    RankTemplate(id: "ways-to-spend-a-summer-day", title: "Ways to Spend a Summer Day", emoji: "☀️", category: .lifestyle, items: [
        TemplateItem(name: "Beach day", emoji: "🏖️"),
        TemplateItem(name: "Pool party", emoji: "🏊"),
        TemplateItem(name: "Road trip", emoji: "🚗"),
        TemplateItem(name: "Camping", emoji: "⛺"),
        TemplateItem(name: "City break", emoji: "🏙️"),
        TemplateItem(name: "Music festival", emoji: "🎶"),
        TemplateItem(name: "Theme park", emoji: "🎢"),
        TemplateItem(name: "Hiking", emoji: "🥾"),
        TemplateItem(name: "Picnic", emoji: "🧺"),
        TemplateItem(name: "Bike ride", emoji: "🚲"),
        TemplateItem(name: "Barbecue", emoji: "🍖"),
        TemplateItem(name: "Stargazing", emoji: "🌌")
    ]),
    RankTemplate(id: "car-brands", title: "Car Brands", emoji: "🚗", category: .lifestyle, items: [
        TemplateItem(name: "Ferrari"),
        TemplateItem(name: "Porsche"),
        TemplateItem(name: "Tesla"),
        TemplateItem(name: "BMW"),
        TemplateItem(name: "Mercedes-Benz"),
        TemplateItem(name: "Audi"),
        TemplateItem(name: "Toyota"),
        TemplateItem(name: "Lamborghini"),
        TemplateItem(name: "Ford"),
        TemplateItem(name: "Honda"),
        TemplateItem(name: "Jeep"),
        TemplateItem(name: "Rolls-Royce")
    ])
]
