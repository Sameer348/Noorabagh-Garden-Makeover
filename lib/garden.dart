import 'package:flutter/painting.dart';

/// Star tokens for each piece of a garden: fifteen in all, one for each level.
const starCosts = [1, 4, 2, 3, 3, 2];
const slotsPerArea = 6, undone = 3;

/// The pictures of a garden are drawn on a canvas of this size.
const canvas = Size(1440, 2160);

enum Who {
  laleh('Laleh', Color(0xFF14776B)),
  karim('Ustad Karim', Color(0xFF9A3A32)),
  moti('Moti', Color(0xFF1F55B0));

  const Who(this.label, this.color);
  final String label;
  final Color color;
}

class Slot {
  const Slot(this.name, this.styles);
  final String name;
  final List<String> styles;
}

class Area {
  const Area(this.name, this.top, this.low, this.slots, this.opening, this.closing);
  final String name;
  final Color top, low;
  final List<Slot> slots;
  final List<(Who, String)> opening, closing;
}

/// Where Moti and Laleh stand, on top of slots 0 to 5.
const friends = 6;

const _l = Who.laleh, _k = Who.karim, _m = Who.moti;
const areas = [
  Area('Gate Court', Color(0xFF3F88B0), Color(0xFFF6DDB4), [
    Slot('Court paving', ['Honey Stone', 'Rose Checker', 'River Slate']),
    Slot('Great gate', ['Blue Dome', 'Copper Crown', 'White Arch']),
    Slot('Lamps', ['Iron Posts', 'Golden Crooks', 'Oil Bowls']),
    Slot('Planters', ['Marigold Pots', 'Orange Trees', 'Lavender Trough']),
    Slot('Bench', ['Carved Marble', 'Slatted Teak', 'Tiled Divan']),
    Slot('Fountain', ['Star Basin', 'Blue Scallop', 'Tipping Jar']),
  ], [
    (_l, 'I draw maps for a living. Every map of this valley has a blank spot, and I am standing in it.'),
    (_k, 'Then your maps are right, young lady. Noorabagh dried up thirty years ago. Mind the step. There is no step.'),
    (_m, 'Kyaaow! (A peacock drops a bit of broken blue tile on her boot.)'),
    (_k, 'Moti likes you. He has thrown things at everyone else. Very well: clear the soil, and let us see if the water remembers the way.'),
  ], [
    (_l, 'It has a front door again! Now people can knock.'),
    (_k, 'Nobody will come. But it is a handsome door.'),
    (_m, '(He has another tile. The two pieces fit together.)'),
  ]),
  Area('Pomegranate Orchard', Color(0xFF3F8F6E), Color(0xFFF3E6B8), [
    Slot('Orchard paths', ['Clay Weave', 'Sand Checker', 'Bark Brick']),
    Slot('Fruit store', ['Red Tile Roof', 'Flat Roof', 'Blue Shutters']),
    Slot('Old tree', ['Pomegranate', 'Orange', 'Plum']),
    Slot('Well', ['Shingle Roof', 'Turquoise Dome', 'Flower Trellis']),
    Slot('Picnic rug', ['Crimson Star', 'Round Teal', 'Violet Weave']),
    Slot('Harvest cart', ['Blue Cart', 'Market Stall', 'Five Baskets']),
  ], [
    (_l, 'Karim, these trees are not dead. Look, the wood is green inside.'),
    (_k, 'Hmph. Stubborn. They get that from the woman who planted them. Begum Noor argued with the weather and usually won.'),
    (_l, 'She is the Noor in Noorabagh?'),
    (_k, 'She is. Match beside the clay jars to break them open. She hid them everywhere, and never once told me what was inside.'),
  ], [
    (_k, 'I have not tasted one of these in thirty years. It is too sour. It is perfect.'),
    (_m, '(Moti has a red beak, a guilty look and one more tile.)'),
    (_l, 'It is not a broken plate, is it? It is a picture of something.'),
  ]),
  Area('Water Court', Color(0xFF2B7FA8), Color(0xFFDDF0EE), [
    Slot('Marble walks', ['Ivory and Blue', 'Sea Checker', 'Dune Brick']),
    Slot('Water stairs', ['Ivory Fall', 'Red Fort Fall', 'Silver Fall']),
    Slot('Tall trees', ['Cypress Trio', 'Clipped Spires', 'Date Palms']),
    Slot('Waterwheel', ['Oak Wheel', 'Grey Wheel', 'Red Wheel']),
    Slot('Pool', ['Star Pool', 'Long Pool', 'Flower Pool']),
    Slot('Crossing', ['Red Footbridge', 'Brick Arch', 'Star Stones']),
  ], [
    (_l, 'Every channel in the garden starts in this court. Karim, there is a wheel here, and it has been locked from the inside.'),
    (_k, 'Has it. Well. Old things jam.'),
    (_m, 'Kyow. (He looks at Karim for a long time.)'),
    (_k, 'The koi are stuck in the upper pool. Let us get them down first, and talk about wheels later.'),
  ], [
    (_l, 'Listen to it! It sounds like the whole place is breathing.'),
    (_k, 'She used to say that. Those exact words.'),
    (_l, 'Karim, you did not just work here, did you?'),
  ]),
  Area('Rose Terrace', Color(0xFFB0617A), Color(0xFFFBE3CF), [
    Slot('Terrace floor', ['Blush Stone', 'Linen Checker', 'Copper Brick']),
    Slot('Pergola', ['White Beams', 'Oak Lattice', 'Marble Columns']),
    Slot('Swing', ['Painted Swing', 'Golden Hoop', 'Walnut Swing']),
    Slot('Sundial', ['Marble Dial', 'Sandstone Dial', 'Star Globe']),
    Slot('Rose bed', ['Red Oval', 'Yellow Square', 'White Star']),
    Slot('Tea table', ['Scalloped Cloth', 'Green Star Table', 'Floor Cushions']),
  ], [
    (_l, 'Thorns as thick as my thumb. Did nobody prune anything?'),
    (_k, 'It was hers to prune. I could not. Bindweed spreads when you ignore it, you know. So do other things.'),
    (_l, 'Such as?'),
    (_k, 'Such as not saying sorry. Pass me the shears.'),
  ], [
    (_k, 'She sat there. I sat here. We played chess, and I lost for eleven years.'),
    (_l, 'Did you ever let her win?'),
    (_k, 'Let her? Child, I cheated and still lost.'),
    (_m, '(Another tile. He sets it down very gently this time.)'),
  ]),
  Area('Peacock Lawn', Color(0xFF2E8F8A), Color(0xFFEAF0CC), [
    Slot('Lawn walks', ['Moss Stone', 'Straw Checker', 'Rain Brick']),
    Slot('Aviary', ['Golden Cage', 'White Cage', 'Sea-green Cage']),
    Slot('Topiary', ['Stacked Balls', 'Spiral', 'Leafy Peacock']),
    Slot('Dovecote', ['Whitewash Tower', 'Brick Tower', 'Post House']),
    Slot('Lotus pond', ['Wild Pond', 'Tiled Pond', 'Moti\'s Pond']),
    Slot('Day bed', ['Teal Divan', 'Canopy Bed', 'Rust Divan']),
  ], [
    (_m, 'KYAAAOW! (He has been waiting for this one.)'),
    (_l, 'All right, all right, Your Majesty. These jars have a glaze on them. They will need two good knocks.'),
    (_k, 'Laleh. When we are done here I must tell you who locked that wheel.'),
  ], [
    (_k, 'It was me. The year of the long drought, the village below had nothing. Noor told me to send them all our water. So I shut the garden off, and I turned the key.'),
    (_l, 'That was kind. Why hide it?'),
    (_k, 'Because she asked me to open it again when the rains came. They came the spring after she died. I could not bear to see it bloom without her.'),
    (_m, '(Moti leans his whole head on Karim\'s knee.)'),
  ]),
  Area('Moon Pavilion', Color(0xFF26306E), Color(0xFF7C78B8), [
    Slot('Night walks', ['Moonlit Brick', 'Midnight Checker', 'Lilac Brick']),
    Slot('Pavilion', ['White Pavilion', 'Rose Pavilion', 'Golden Pavilion']),
    Slot('Lanterns', ['Amber Lanterns', 'Paper Lanterns', 'Little Stars']),
    Slot('Star finder', ['Ring Globe', 'Telescope', 'Astrolabe']),
    Slot('Fire bowl', ['Stone Ring', 'Iron Bowl', 'Blue Bowl']),
    Slot('Moonflowers', ['White Ring', 'Blue Spires', 'Flower Arch']),
  ], [
    (_l, 'The last garden. And the last gap in the tile picture. It is a star, Karim. Eight points.'),
    (_k, 'It is the lid of the main spring. She broke it into pieces and gave them to a very small chick to look after.'),
    (_m, '(The very small chick, now enormous, puffs out his chest.)'),
    (_l, 'She knew you would need a reason to come back. Shall we?'),
  ], [
    (_k, 'There. Turn it with me. Slowly. She is old, and so am I.'),
    (_l, 'I can hear people. Karim, there are lanterns coming up the hill! It is the whole village!'),
    (_k, 'They kept our water for thirty years. I suppose they have come to bring it back.'),
    (_l, 'I finished the map. No blank spot. Just one word: Noorabagh.'),
    (_m, 'Kyow. (For once, quietly.)'),
  ]),
];
