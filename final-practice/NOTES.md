# Final Practice -- Notes

## Task 5: the monitoring signal

The CloudWatch alarm on EC2 CPUUtilization would have revealed that the broken Deployment in Task 2 caused repeated pod crashes and restarts, driving sustained high CPU on the instance as kubelet and the container runtime continuously tried to restart failing pods. I chose an 80% threshold over two consecutive 60-second periods because brief spikes are normal during rollouts, but sustained saturation indicates the application is not making progress and the node is overwhelmed.

