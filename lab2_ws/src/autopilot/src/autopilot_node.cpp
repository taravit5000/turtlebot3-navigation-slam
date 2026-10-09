#include <cmath>

#include "rclcpp/rclcpp.hpp"
#include "sensor_msgs/msg/laser_scan.hpp"
#include "geometry_msgs/msg/twist.hpp"

class AutoPilot : public rclcpp::Node
{
public:
    AutoPilot() : Node("autopilot")
    {
        // Subscriber to /scan
        scan_sub_ = this->create_subscription<sensor_msgs::msg::LaserScan>(
            "/scan", rclcpp::SensorDataQoS(),
            std::bind(&AutoPilot::scan_callback, this, std::placeholders::_1));

        // Publisher to /cmd_vel
        cmd_pub_ = this->create_publisher<geometry_msgs::msg::Twist>("/cmd_vel", 10);

        // Tuning parameters (default values below). Change them while the robot runs:
        //   ros2 param set /autopilot scan_angle 40
        //   ros2 param set /autopilot obstacle_distance 0.35
        //   ros2 param set /autopilot forward_speed 0.15
        //   ros2 param set /autopilot turn_speed 0.8
        this->declare_parameter("scan_angle", 20);           // IV: 0, 20, 40 degrees each side
        this->declare_parameter("obstacle_distance", 0.3);   // metres
        this->declare_parameter("forward_speed", 0.05);       // m/s (Burger max 0.22 m/s)
        this->declare_parameter("turn_speed", 0.3);          // rad/s (Burger max 2.84 rad/s)
    }

private:
    void scan_callback(const sensor_msgs::msg::LaserScan::SharedPtr msg)
    {
        auto cmd_msg = geometry_msgs::msg::Twist();

        // Read the parameters on every scan, so "ros2 param set" works immediately
        const int SCAN_ANGLE = this->get_parameter("scan_angle").as_int();
        const double OBSTACLE_DISTANCE = this->get_parameter("obstacle_distance").as_double();
        const double FORWARD_SPEED = this->get_parameter("forward_speed").as_double();
        const double TURN_SPEED = this->get_parameter("turn_speed").as_double();

        // Index 0 is straight ahead; index i is i degrees to the LEFT,
        // index (size - i) is i degrees to the RIGHT.
        int size = msg->ranges.size();
        bool isObstacleDetectedL = false;
        bool isObstacleDetectedR = false;
        float minL = msg->range_max;  // closest valid reading on each side (for printing)
        float minR = msg->range_max;

        for (int index = 0; index < SCAN_ANGLE && index < size; index++)
        {
            float left = msg->ranges[index];
            float right = msg->ranges[(size - index) % size];  // % size: size - 0 -> index 0

            // 0 or inf means "no reading", so ignore it
            if (std::isfinite(left) && left > msg->range_min && left < minL) minL = left;
            if (std::isfinite(right) && right > msg->range_min && right < minR) minR = right;

            if (std::isfinite(left) && left > msg->range_min && left < OBSTACLE_DISTANCE)
            {
                isObstacleDetectedL = true;
            }
            if (std::isfinite(right) && right > msg->range_min && right < OBSTACLE_DISTANCE)
            {
                isObstacleDetectedR = true;
            }
        }

        if (isObstacleDetectedL)
        {
            cmd_msg.linear.x = 0.0;
            cmd_msg.angular.z = -TURN_SPEED; // obstacle on the left -> spin right
        }
        else if (isObstacleDetectedR)
        {
            cmd_msg.linear.x = 0.0;
            cmd_msg.angular.z = TURN_SPEED;  // obstacle on the right -> spin left
        }
        else
        {
            cmd_msg.linear.x = FORWARD_SPEED; // move forward
            cmd_msg.angular.z = 0.0;
        }

        cmd_pub_->publish(cmd_msg);

        // Real-time status, printed at most every 0.5 s
        const char * action = isObstacleDetectedL ? "SPIN RIGHT" :
                              isObstacleDetectedR ? "SPIN LEFT" : "FORWARD";
        RCLCPP_INFO_THROTTLE(this->get_logger(), *this->get_clock(), 500,
            "L: %.2f m | R: %.2f m | %-10s | v=%.2f w=%.2f | angle=%d thr=%.2f",
            minL, minR, action, cmd_msg.linear.x, cmd_msg.angular.z,
            SCAN_ANGLE, OBSTACLE_DISTANCE);
    }

    rclcpp::Subscription<sensor_msgs::msg::LaserScan>::SharedPtr scan_sub_;
    rclcpp::Publisher<geometry_msgs::msg::Twist>::SharedPtr cmd_pub_;
};

int main(int argc, char **argv)
{
    rclcpp::init(argc, argv);
    rclcpp::spin(std::make_shared<AutoPilot>());
    rclcpp::shutdown();
    return 0;
}
