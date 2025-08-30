#include <algorithm>
#include <cmath>
#include <limits>
#include "gestures.hpp"
#include <godot_cpp/core/class_db.hpp>
// #include <godot_cpp/variant/utility_functions.hpp> 										// DEBUG

#define ASPECT_MARGIN 2.5
#define K 1
#define E 0.008

#define DISTANCE_MARGIN 0.3
#define N_POINTS 32.6
#define COMPARE_MARGIN 0.27
#define COMPARE_UPPER_BORDER 0.65
#define PT_RATIO_BORDER 0.65

using namespace godot;

float distance(const Vector2 &A, const Vector2 &B) {
    return std::hypot(A.x - B.x, A.y - B.y);
}

// Функция для вычисления расстояния от прямой (A, B) до точки P
float distance_from_line_to_point(const Vector2 &A, const Vector2 &B, const Vector2 &P) {
    // Вектор AB
    Vector2 AB = B - A;
    // Вектор AP
    Vector2 AP = P - A;
    
    // Проекция AP на AB
    float projection = AP.dot(AB) / AB.length_squared();
    
    // Ближайшая точка на прямой AB к точке P
    Vector2 closest_point;
    
    if (projection < 0.0f) {
        // Если проекция выходит за пределы отрезка со стороны A
        closest_point = A;
    } else if (projection > 1.0f) {
        // Если проекция выходит за пределы отрезка со стороны B
        closest_point = B;
    } else {
        // Ближайшая точка находится на отрезке AB
        closest_point = A + AB * projection;
    }
    
    // Расстояние от точки P до ближайшей точки на прямой AB
    return (P - closest_point).length();
}

// функция предобработки кривой
void Gestures::_preprocess () {
	// масштабируем кривую в [0, 1] по координатам х и у с учетом порогового значения 
	Vector2 diff = _max_border - _min_border;
	float delta_x = _max_border.x - _min_border.x;
	float delta_y = _max_border.y - _min_border.y;
	if (delta_x == 0) {
		// кривая - вертикальная линия
		for (size_t i = 0; i < _points.size(); i++) {
			_points[i].y = (_points[i].y - _min_border.y) / diff.y;
			_points[i].x = 0.0;
		}
		// выполняем оценку длины отмасштабированной кривой
		_target_length /= diff.y;
	} else if  (delta_y == 0) {
		// кривая - горизонтальная линия
		for (size_t i = 0; i < _points.size(); i++) {
			_points[i].x = (_points[i].x - _min_border.x) / diff.x;
			_points[i].y = 0.0;
		}
		// выполняем оценку длины отмасштабированной кривой
		_target_length /= diff.x;
	} else {
		float aspect = delta_x / delta_y;
		if ((aspect > ASPECT_MARGIN) || (aspect < 1.0 / ASPECT_MARGIN))	{
			// соотношение сторон оригинальной кривой, отклоняется от порогового значения
			// необходимо ограничить масштабирование по одной из осей
			if (delta_x >= delta_y) {
				// ограничение по оси у
				diff.y = diff.x * ASPECT_MARGIN;
			} else {
				// ограничение по оси х
				diff.x = diff.y * ASPECT_MARGIN;
			}
		}
		// масштабирование кривой
		for (size_t i = 0; i < _points.size(); i++) 
			_points[i] = (_points[i] - _min_border) / diff;
		// выполняем оценку длины отмасштабированной кривой
		// _target_length = 0.0;
		// for (size_t i = 1; i < _points.size(); i++) 
		// 	_target_length += distance(_points[i], _points[i-1]);
		_target_length /= std::hypot(diff.x / 1.41, diff.y / 1.41);
		// _target_length /= std::sqrt((diff.x * diff.x + diff.y * diff.y) / 2);
	}

	// сглаживаем кривую
	// сохраняем первые К точек
	for (size_t i = 0; i < K; i++)
		_target_curve.push_back(_points[i]);	
	// обрабатываем точки посередине
	for (size_t i = K; i < _points.size() - K; i++) {
		// рассматриваем точки в окрестности текущей
		float x = 0.0;
		float y = 0.0;
		for (size_t j = i - K; j < i + K + 1; j++) {
			x += _points[j].x;
			y += _points[j].y;
		}
		// вычисляем сглаженные координаты х и y
		x /= K * 2 + 1;
		y /= K * 2 + 1;
		// сохраняем сглаженную точку
		_target_curve.push_back(Vector2(x, y));
	}
	// сохраняем последние К точек
	for (size_t i = _points.size() - K; i < _points.size(); i++)
		_target_curve.push_back(_points[i]);
}

// регистрация методов класса для Godot
void Gestures::_bind_methods() {
	ClassDB::bind_method(D_METHOD("add_point"), &Gestures::add_point);
	ClassDB::bind_method(D_METHOD("compare"), &Gestures::compare);
	ClassDB::bind_method(D_METHOD("clear_points"), &Gestures::clear_points);
}

// конструктор класса
Gestures::Gestures() {
	std::array<std::vector<Vector2>, N_PATTERNS> _patterns = {
		// треугольник
   		std::vector<Vector2>{Vector2(0.00f, 1.00f), Vector2(0.05f, 0.90f), Vector2(0.10f, 0.80f),
   		                     Vector2(0.15f, 0.70f), Vector2(0.20f, 0.60f), Vector2(0.25f, 0.50f),
   		                     Vector2(0.30f, 0.40f), Vector2(0.35f, 0.30f), Vector2(0.40f, 0.20f),
   		                     Vector2(0.45f, 0.10f), Vector2(0.50f, 0.00f), Vector2(0.55f, 0.10f),
   		                     Vector2(0.60f, 0.20f), Vector2(0.65f, 0.30f), Vector2(0.70f, 0.40f),
   		                     Vector2(0.75f, 0.50f), Vector2(0.80f, 0.60f), Vector2(0.85f, 0.70f),
   		                 	 Vector2(0.90f, 0.80f), Vector2(0.95f, 0.90f), Vector2(1.00f, 1.00f),
   		                 	 Vector2(0.90f, 1.00f), Vector2(0.80f, 1.00f), Vector2(0.70f, 1.00f),
   		                 	 Vector2(0.60f, 1.00f), Vector2(0.50f, 1.00f), Vector2(0.40f, 1.00f),
   		                 	 Vector2(0.30f, 1.00f), Vector2(0.20f, 1.00f), Vector2(0.10f, 1.00f),
   		                 	 Vector2(0.00f, 1.00f)},

   		// стрелка                	 
   		std::vector<Vector2>{Vector2(0.50f, 0.50f), Vector2(0.40f, 0.50f), Vector2(0.30f, 0.50f),
   		                     Vector2(0.20f, 0.50f), Vector2(0.10f, 0.50f), Vector2(0.00f, 0.50f), 
   		                     Vector2(0.10f, 0.40f), Vector2(0.20f, 0.30f), Vector2(0.30f, 0.20f), 
   		                     Vector2(0.40f, 0.10f), Vector2(0.50f, 0.00f), Vector2(0.60f, 0.10f), 
   		                     Vector2(0.70f, 0.20f), Vector2(0.80f, 0.30f), Vector2(0.90f, 0.40f), 
   		                     Vector2(1.00f, 0.50f), Vector2(0.90f, 0.50f), Vector2(0.80f, 0.50f), 
   		                     Vector2(0.70f, 0.50f), Vector2(0.60f, 0.50f), Vector2(0.50f, 0.50f), 
   		                     Vector2(0.50f, 0.60f), Vector2(0.50f, 0.70f), Vector2(0.50f, 0.80f), 
   		                     Vector2(0.50f, 0.90f), Vector2(0.50f, 1.00f)},

   		// елочка
   		std::vector<Vector2>{Vector2(0.50f, 0.50f), Vector2(0.40f, 0.50f), Vector2(0.30f, 0.50f),
   		                     Vector2(0.20f, 0.50f), Vector2(0.10f, 0.50f), Vector2(0.00f, 0.50f), 
   		                     Vector2(0.10f, 0.40f), Vector2(0.20f, 0.30f), Vector2(0.30f, 0.20f), 
   		                     Vector2(0.40f, 0.10f), Vector2(0.50f, 0.00f), Vector2(0.60f, 0.10f), 
   		                     Vector2(0.70f, 0.20f), Vector2(0.80f, 0.30f), Vector2(0.90f, 0.40f), 
   		                     Vector2(1.00f, 0.50f), Vector2(0.90f, 0.50f), Vector2(0.80f, 0.50f), 
   		                     Vector2(0.70f, 0.50f), Vector2(0.60f, 0.50f), Vector2(0.50f, 0.50f),
   		                 	 Vector2(0.60f, 0.60f), Vector2(0.70f, 0.70f), Vector2(0.80f, 0.80f), 
   		                 	 Vector2(0.90f, 0.90f), Vector2(1.00f, 1.00f), Vector2(0.90f, 1.00f), 
   		                 	 Vector2(0.80f, 1.00f), Vector2(0.70f, 1.00f), Vector2(0.60f, 1.00f), 
   		                 	 Vector2(0.50f, 1.00f), Vector2(0.40f, 1.00f), Vector2(0.30f, 1.00f), 
   		                 	 Vector2(0.20f, 1.00f), Vector2(0.10f, 1.00f), Vector2(0.00f, 1.00f), 
   		                 	 Vector2(0.10f, 0.90f), Vector2(0.20f, 0.80f), Vector2(0.30f, 0.70f), 
   		                 	 Vector2(0.40f, 0.60f), Vector2(0.50f, 0.50f)},

   		// окружность
   		std::vector<Vector2>{Vector2(0.50f, 1.00f), Vector2(0.30f, 0.95f), Vector2(0.20f, 0.90f), 
   		                     Vector2(0.15f, 0.85f), Vector2(0.10f, 0.80f), Vector2(0.05f, 0.70f), 
   		                     Vector2(0.00f, 0.50f), Vector2(0.05f, 0.30f), Vector2(0.10f, 0.20f), 
   		                     Vector2(0.15f, 0.15f), Vector2(0.20f, 0.10f), Vector2(0.30f, 0.05f), 
   		                     Vector2(0.50f, 0.00f), Vector2(0.70f, 0.05f), Vector2(0.80f, 0.10f), 
   		                     Vector2(0.85f, 0.15f), Vector2(0.90f, 0.20f), Vector2(0.95f, 0.30f), 
   		                     Vector2(1.00f, 0.50f), Vector2(0.95f, 0.70f), Vector2(0.90f, 0.80f), 
   		                     Vector2(0.85f, 0.85f), Vector2(0.80f, 0.90f), Vector2(0.70f, 0.95f), 
   		                     Vector2(0.50f, 1.00f)},

   		// бесконечность
   		std::vector<Vector2>{Vector2(0.00f, 0.50f), Vector2(0.05f, 0.20f), Vector2(0.10f, 0.10f), 
   		                     Vector2(0.15f, 0.05f), Vector2(0.25f, 0.00f), Vector2(0.35f, 0.05f), 
   		                     Vector2(0.40f, 0.10f), Vector2(0.45f, 0.20f), Vector2(0.50f, 0.50f), 
   		                     Vector2(0.55f, 0.80f), Vector2(0.60f, 0.90f), Vector2(0.65f, 0.95f), 
   		                     Vector2(0.75f, 1.00f), Vector2(0.85f, 0.95f), Vector2(0.90f, 0.90f), 
   		                     Vector2(0.95f, 0.80f), Vector2(1.00f, 0.50f), Vector2(0.95f, 0.20f), 
   		                     Vector2(0.90f, 0.10f), Vector2(0.85f, 0.05f), Vector2(0.75f, 0.00f), 
   		                     Vector2(0.65f, 0.05f), Vector2(0.60f, 0.10f), Vector2(0.55f, 0.20f), 
   		                     Vector2(0.50f, 0.50f), Vector2(0.45f, 0.80f), Vector2(0.40f, 0.90f), 
   		                     Vector2(0.35f, 0.95f), Vector2(0.25f, 1.00f), Vector2(0.15f, 0.95f), 
   		                     Vector2(0.10f, 0.90f), Vector2(0.05f, 0.80f), Vector2(0.00f, 0.50f),},

   		// четырехлистник
   		std::vector<Vector2>{Vector2(0.00f, 0.50f), Vector2(0.05f, 0.40f), Vector2(0.10f, 0.35f), 
   							 Vector2(0.20f, 0.35f), Vector2(0.35f, 0.40f), Vector2(0.45f, 0.45f), 
   							 Vector2(0.50f, 0.50f), Vector2(0.55f, 0.55f), Vector2(0.65f, 0.60f), 
   							 Vector2(0.80f, 0.65f), Vector2(0.90f, 0.65f), Vector2(0.95f, 0.60f), 
   							 Vector2(1.00f, 0.50f), Vector2(0.95f, 0.40f), Vector2(0.90f, 0.35f), 
   							 Vector2(0.80f, 0.35f), Vector2(0.45f, 0.55f), Vector2(0.40f, 0.65f), 
   							 Vector2(0.35f, 0.80f), Vector2(0.35f, 0.90f), Vector2(0.40f, 0.95f), 
   							 Vector2(0.50f, 1.00f), Vector2(0.60f, 0.95f), Vector2(0.65f, 0.90f), 
   							 Vector2(0.65f, 0.80f), Vector2(0.60f, 0.65f), Vector2(0.55f, 0.55f), 
   							 Vector2(0.50f, 0.50f), Vector2(0.45f, 0.45f), Vector2(0.40f, 0.35f), 
   							 Vector2(0.35f, 0.20f), Vector2(0.35f, 0.10f), Vector2(0.40f, 0.05f), 
   							 Vector2(0.50f, 0.00f), Vector2(0.60f, 0.05f), Vector2(0.65f, 0.10f), 
   							 Vector2(0.65f, 0.20f), Vector2(0.60f, 0.35f), Vector2(0.55f, 0.45f), 
   							 Vector2(0.50f, 0.50f), Vector2(0.45f, 0.55f), Vector2(0.35f, 0.60f), 
   							 Vector2(0.20f, 0.65f), Vector2(0.10f, 0.65f), Vector2(0.05f, 0.60f), 
   							 Vector2(0.00f, 0.50f),},

   		// домик
   		std::vector<Vector2>{Vector2(1.00f, 1.00f), Vector2(0.85f, 0.90f), Vector2(0.70f, 0.80f), 
   							 Vector2(0.50f, 0.65f), Vector2(0.30f, 0.50f), Vector2(0.15f, 0.40f), 
   							 Vector2(0.00f, 0.30f), Vector2(0.20f, 0.30f), Vector2(0.40f, 0.30f), 
   							 Vector2(0.60f, 0.30f), Vector2(0.80f, 0.30f), Vector2(1.00f, 0.30f), 
   							 Vector2(1.00f, 0.50f), Vector2(0.85f, 0.20f), Vector2(0.65f, 0.10f), 
   							 Vector2(0.50f, 0.00f), Vector2(0.35f, 0.10f), Vector2(0.15f, 0.20f), 
   							 Vector2(0.00f, 0.30f), Vector2(0.00f, 0.45f), Vector2(0.00f, 0.60f), 
   							 Vector2(0.00f, 0.70f), Vector2(0.00f, 0.85f), Vector2(0.00f, 1.00f), 
   							 Vector2(0.20f, 1.00f), Vector2(0.40f, 1.00f), Vector2(0.60f, 1.00f), 
   							 Vector2(0.80f, 1.00f), Vector2(1.00f, 1.00f), Vector2(1.00f, 0.85f), 
   							 Vector2(1.00f, 0.70f), Vector2(1.00f, 0.60f), Vector2(1.00f, 0.45f), 
   							 Vector2(1.00f, 0.30f), Vector2(0.85f, 0.40f), Vector2(0.70f, 0.50f), 
   							 Vector2(0.50f, 0.65f), Vector2(0.30f, 0.80f), Vector2(0.15f, 0.90f), 
   							 Vector2(0.00f, 1.00f),},

   		// сердечко
   		std::vector<Vector2>{Vector2(0.50f, 1.00f), Vector2(0.35f, 0.90f), Vector2(0.25f, 0.80f), 
   							 Vector2(0.15f, 0.70f), Vector2(0.05f, 0.55f), Vector2(0.00f, 0.35f), 
   							 Vector2(0.05f, 0.15f), Vector2(0.15f, 0.05f), Vector2(0.30f, 0.00f), 
   							 Vector2(0.40f, 0.05f), Vector2(0.45f, 0.10f), Vector2(0.50f, 0.30f), 
   							 Vector2(0.55f, 0.10f), Vector2(0.60f, 0.05f), Vector2(0.70f, 0.00f), 
   							 Vector2(0.85f, 0.05f), Vector2(0.95f, 0.15f), Vector2(1.00f, 0.35f), 
   							 Vector2(0.95f, 0.55f), Vector2(0.85f, 0.70f), Vector2(0.75f, 0.80f), 
   							 Vector2(0.65f, 0.90f), Vector2(0.50f, 1.00f),},

   		// молния
   		std::vector<Vector2>{Vector2(0.00f, 1.00f), Vector2(0.10f, 0.95f), Vector2(0.20f, 0.90f), 
   							 Vector2(0.30f, 0.85f), Vector2(0.40f, 0.80f), Vector2(0.50f, 0.75f), 
   							 Vector2(0.60f, 0.70f), Vector2(0.70f, 0.65f), Vector2(0.80f, 0.60f), 
   							 Vector2(0.90f, 0.55f), Vector2(1.00f, 0.50f), Vector2(0.90f, 0.50f), 
   							 Vector2(0.80f, 0.50f), Vector2(0.70f, 0.50f), Vector2(0.60f, 0.50f), 
   							 Vector2(0.50f, 0.50f), Vector2(0.40f, 0.50f), Vector2(0.30f, 0.50f), 
   							 Vector2(0.20f, 0.50f), Vector2(0.10f, 0.50f), Vector2(0.00f, 0.50f), 
   							 Vector2(0.10f, 0.45f), Vector2(0.20f, 0.40f), Vector2(0.30f, 0.35f), 
   							 Vector2(0.40f, 0.30f), Vector2(0.50f, 0.25f), Vector2(0.60f, 0.20f), 
   							 Vector2(0.70f, 0.15f), Vector2(0.80f, 0.10f), Vector2(0.90f, 0.05f), 
   							 Vector2(1.00f, 0.00f),},

   		// спираль
   		std::vector<Vector2>{Vector2(0.00f, 0.50f), Vector2(0.05f, 0.30f), Vector2(0.15f, 0.15f), 
   							 Vector2(0.30f, 0.05f), Vector2(0.50f, 0.00f), Vector2(0.70f, 0.05f), 
   							 Vector2(0.85f, 0.15f), Vector2(0.95f, 0.30f), Vector2(1.00f, 0.50f), 
   							 Vector2(0.95f, 0.70f), Vector2(0.85f, 0.85f), Vector2(0.70f, 0.95f), 
   							 Vector2(0.50f, 1.00f), Vector2(0.35f, 0.95f), Vector2(0.25f, 0.80f), 
   							 Vector2(0.20f, 0.60f), Vector2(0.20f, 0.50f), Vector2(0.25f, 0.35f), 
   							 Vector2(0.40f, 0.25f), Vector2(0.50f, 0.25f), Vector2(0.65f, 0.30f), 
   							 Vector2(0.75f, 0.45f), Vector2(0.75f, 0.50f), Vector2(0.75f, 0.60f), 
   							 Vector2(0.70f, 0.70f), Vector2(0.65f, 0.75f), Vector2(0.60f, 0.75f), 
   							 Vector2(0.55f, 0.70f), Vector2(0.50f, 0.60f), Vector2(0.50f, 0.50f),},
	};
	for (size_t i = 0; i < N_PATTERNS; i++)
   	{
   	    _pattern_trees[i] = std::make_unique<KDTreeData>(_patterns[i]);
   	    _pattern_lengths[i] = 0.0;
   	    for (size_t j = 0; j < _patterns[i].size() - 1; j++)
   	    	_pattern_lengths[i] += distance(_patterns[i][j], _patterns[i][j + 1]);
   	}

	_points.clear();
	_target_curve.clear();
	_target_length = 0.0;
	_max_border = Vector2(0.0, 0.0);
	_min_border = Vector2(0.0, 0.0);

	UtilityFunctions::print("ASPECT_MARGIN: ", ASPECT_MARGIN);				// DEBUG
	UtilityFunctions::print("K: ", K);				// DEBUG
	UtilityFunctions::print("DISTANCE_MARGIN: ", DISTANCE_MARGIN);				// DEBUG
	UtilityFunctions::print("COMPARE_MARGIN: ", COMPARE_MARGIN);				// DEBUG
	UtilityFunctions::print("PT_RATIO_BORDER: ", PT_RATIO_BORDER);				// DEBUG
}

// деструктор класса
Gestures::~Gestures() {}

// добавление новой точки в кривую
void Gestures::add_point(const Vector2 &point) {
	// находим границы кривой для последующего масштабирования
	if (_points.empty()) {
		_max_border = point;
		_min_border = point;
	} else {
		_target_length += distance(_points[_points.size() - 1], point);
		if (point.x > _max_border.x)
			_max_border.x = point.x;
		else if (point.x < _min_border.x)
			_min_border.x = point.x;

		if (point.y > _max_border.y)
			_max_border.y = point.y;
		else if (point.y < _min_border.y)
			_min_border.y = point.y;
	}

	_points.push_back(point);
}

// Функция для вычисления направленного расстояния Хаусдорфа от кривой A к кривой B
float directed_hausdorff_distance(const PointCloud& cloud_A, const KDTreeData& tree_B)
{
    float max_dist = 0.0f;
    
    for (const auto& point : cloud_A.pts)
    {
        float query_pt[2] = {point.x, point.y};
        unsigned int ret_index;
        float out_dist_sqr;
        
        tree_B.index.knnSearch(&query_pt[0], 1, &ret_index, &out_dist_sqr);
        
        float dist = std::sqrt(out_dist_sqr);
        if (dist > max_dist)
        {
            max_dist = dist;
        }
    }
    
    return max_dist;
}

// Функция для вычисления полного расстояния Хаусдорфа между двумя кривыми
float hausdorff_distance(const std::vector<Vector2>& curve_A, KDTreeData& tree_A, const KDTreeData& tree_B)
{
    PointCloud cloud_A;
    cloud_A.pts = curve_A;
    
    float dist_AB = directed_hausdorff_distance(cloud_A, tree_B);
    float dist_BA = directed_hausdorff_distance(tree_B.cloud, tree_A);
    
    return std::max(dist_AB, dist_BA);
}

// функция сравнения кривой с шаблонами
int Gestures::compare() {
	// если недостаточно точек возвращаем -1
	if (_points.size() < 5)
		return -1;
	// предобработка кривой
	_preprocess();
	// UtilityFunctions::print("target length: ", _target_length, "\n");				// DEBUG

	// если кривая вырождена в точку возвращаем -1
	if (_target_curve.size() < 2)
		return -1;

	// сравенение с шаблонами методом расстояний хаусдорфа
	std::array<float, N_PATTERNS> distances;
    
    // Построить k-d дерево для целевой кривой
    KDTreeData target_tree(_target_curve);
    
    // UtilityFunctions::print("pattern lengths:");				// DEBUG
    for (size_t i = 0; i < N_PATTERNS; i++)
    {
    	// UtilityFunctions::print(_pattern_lengths[i]);				// DEBUG
    	// сравниваем длины кривых
    	if ((_target_length > _pattern_lengths[i] - DISTANCE_MARGIN) &&
    		(_target_length < _pattern_lengths[i] + DISTANCE_MARGIN))

    		// если длины равны с заданной погрешностью вычисляем расстояние хаусдорфа
        	distances[i] = hausdorff_distance(_target_curve, target_tree, *_pattern_trees[i]);
        else
        	// если длины сильно отличаются присваиваем расстоянию большое значение
        	distances[i] = 1.0;
    }

    // UtilityFunctions::print("\nhausdorf distances:");				// DEBUG
    // for (size_t i = 0; i < distances.size(); i++)  										// DEBUG
		// UtilityFunctions::print(distances[i], ", "); 									// DEBUG
	// UtilityFunctions::print("\n"); 														// DEBUG

	float pt_ratio = N_POINTS / _target_curve.size();
	pt_ratio = pt_ratio < PT_RATIO_BORDER ? PT_RATIO_BORDER : pt_ratio;
	float margin = COMPARE_MARGIN * pt_ratio;
	margin = margin > COMPARE_UPPER_BORDER ? COMPARE_UPPER_BORDER : margin;
	// UtilityFunctions::print("pattern to target ratio = ", pt_ratio, "\n");				// DEBUG
	// UtilityFunctions::print("margin = ", margin, "\n");									// DEBUG
	int min_i = -1;
	float min_dist = 100.0f;
	for (size_t i = 0; i < distances.size(); i++)
		if (distances[i] < margin)
			if (distances[i] < min_dist) {
				min_dist = distances[i];
				min_i = i;
			} 

	return min_i;
}

// отчистка кривой (удаление всех точек)
void Gestures::clear_points() {
	_points.clear();
	_target_curve.clear();
	_target_length = 0.0;
}