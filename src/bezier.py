def clip(x, min_val, max_val):
    return min_val if x < min_val else max_val if x > max_val else x

def get_bezier(p1x, p1y, p2x, p2y, cache_size=1000):
    p1x = clip(p1x, 0, 1)
    p2x = clip(p2x, 0, 1)
    cx = 3.0 * p1x
    bx = 3.0 * (p2x - p1x) - cx
    ax = 1.0 - cx - bx
    cy = 3.0 * p1y
    by = 3.0 * (p2y - p1y) - cy
    ay = 1.0 - cy - by
    def sample_x(t):
        return ((ax * t + bx) * t + cx) * t
    def sample_y(t):
        return ((ay * t + by) * t + cy) * t
    lookup_table = []
    step = 1.0 / cache_size
    for i in range(cache_size + 1):
        t = i * step
        lookup_table.append((sample_x(t), sample_y(t)))
    def solve_t_for_x(x_val, epsilon=1e-7, max_iterations=10):
        idx = int(x_val * cache_size)
        idx = max(0, min(idx, cache_size - 1))
        x0, _ = lookup_table[idx]
        x1, _ = lookup_table[idx + 1]
        if abs(x1 - x0) > 1e-10:
            t = idx * step + (x_val - x0) / (x1 - x0) * step
        else:
            t = idx * step
        for _ in range(max_iterations):
            current_x = sample_x(t)
            if abs(current_x - x_val) < epsilon:
                return t
            derivative = (3 * ax * t + 2 * bx) * t + cx
            if abs(derivative) < 1e-6:
                break
            t = t - (current_x - x_val) / derivative
            if t < 0: t = 0
            if t > 1: t = 1
        return t
    def bezier_func(x):
        if x <= 0:
            return sample_y(0)
        if x >= 1:
            return sample_y(1)
        t = solve_t_for_x(x)
        return sample_y(t)
    
    return bezier_func