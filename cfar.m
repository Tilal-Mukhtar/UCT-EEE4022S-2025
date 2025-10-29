function [target_detected, detection_threshold] = cfar(input_sig, num_train, num_guard, prob_fa)  
    load("clutter_map.mat", clutter_map);
    num_cells = length(input_sig);
    detection_threshold = zeros(1, num_cells);
    target_detected = zeros(1, num_cells);
    threshold_factor = chi2inv(1 - prob_fa, 2 * num_train); 

    for i = num_train + num_guard + 1 : num_cells - num_train - num_guard
        training_cells = [input_sig(i - num_train : i - 1), input_sig(i + 1 : i + num_train)];
        
        noise_estimate = mean(training_cells);
        
        detection_threshold(i) = threshold_factor * (noise_estimate + clutter_map(i));
        
        if input_sig(i) > detection_threshold(i)
            target_detected(i) = 1;
        end
    end
end