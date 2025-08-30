#include "gestures.hpp"

using namespace godot;

int main () {
	Gestures gestures;
	gestures.add_point(Vector2(160, 70));
	gestures.add_point(Vector2(300, 15));
	gestures.add_point(Vector2(160, 20));
	gestures.add_point(Vector2(25, 18));

	gestures.compare();

	return 0;
}