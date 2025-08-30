#ifndef GESTURES_HPP
#define GESTURES_HPP

#include <array>
#include <vector>
#include <memory>
#include "nanoflann.hpp"
#include <godot_cpp/classes/node2d.hpp>

#define N_PATTERNS 10

namespace godot {

// Адаптер для nanoflann для работы с std::vector<Vector2>
struct PointCloud {
    std::vector<Vector2> pts;

    inline size_t kdtree_get_point_count() const { return pts.size(); }

    inline float kdtree_distance(const float* p1, const size_t idx_p2, size_t /*size*/) const {
        const float d0 = p1[0] - pts[idx_p2].x;
        const float d1 = p1[1] - pts[idx_p2].y;
        return d0*d0 + d1*d1;
    }

    inline float kdtree_get_pt(const size_t idx, int dim) const {
        if (dim == 0) return pts[idx].x;
        else return pts[idx].y;
    }

    template <class BBOX>
    bool kdtree_get_bbox(BBOX& /*bb*/) const { return false; }
};

// Структура для хранения k-d деревьев
struct KDTreeData {
    PointCloud cloud;
    nanoflann::KDTreeSingleIndexAdaptor<
        nanoflann::L2_Simple_Adaptor<float, PointCloud>,
        PointCloud,
        2 /* dim */,
        unsigned int /* index type */
    > index;
    
    KDTreeData(const std::vector<Vector2>& points) 
                : cloud({points}), 
                  index(2 /*dim*/, cloud, 
                        nanoflann::KDTreeSingleIndexAdaptorParams(10 /* max leaf */)) {
       
        index.buildIndex();
    }
};

class Gestures : public Node2D {
	GDCLASS(Gestures, Node2D)

private:
	std::array<std::vector<Vector2>, N_PATTERNS> _patterns;
	std::array<std::unique_ptr<KDTreeData>, N_PATTERNS> _pattern_trees;
	std::array<float, N_PATTERNS> _pattern_lengths;
	std::vector<Vector2> _points;
	std::vector<Vector2> _target_curve;
	float _target_length;
	Vector2 _max_border;
	Vector2 _min_border;

	void _preprocess ();

protected:
	static void _bind_methods();

public:
	Gestures();
	~Gestures();

	virtual void add_point(const Vector2 &point);
	virtual int compare();
	virtual void clear_points();
};

}

#endif