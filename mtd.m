receiver_matrix;
load("simulation_variables\receiver_matrix.mat", "receiver_matrix");

baseband_lfm_sig;
load("simulation_variables\baseband_lfm_sig.mat", "baseband_lfm_sig");

mf_receiver_matrix = matched_filter(receiver_matrix, baseband_lfm_sig);

dlc_receiver_matrix = delay_line_canceller(mf_receiver_matrix, 2);

[dfb_receiver_matrix, doppler_filter_bank] = fft_doppler_filter_bank(dlc_receiver_matrix);

clutter_map(sum(receiver_matrix, 2));

num_train = 24;
num_guard = 12;
prob_fa = 10e-3;
[target_detected, detection_threshold] = cfar(dfb_receiver_matrix, num_train, num_guard, prob_fa);
