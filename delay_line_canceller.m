function output_sig = delay_line_canceller(input_sig, num_cancellers)
    num_pulses = size(input_sig, 2);
    for i = 1:num_cancellers
        for j = i+1:num_pulses
            input_sig(:, j) = input_sig(:, j) - input_sig(:, j-i);
        end
    end
    output_sig = input_sig(:, num_cancellers+1:num_pulses);
end