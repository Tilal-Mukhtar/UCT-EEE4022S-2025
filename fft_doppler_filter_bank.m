function [output_sig, doppler_filter_bank] = fft_doppler_filter_bank(input_sig)
    num_samples = size(input_sig, 1);
    filter_order = size(input_sig, 2);
    sample_indices = 1:num_samples;

    sidelobe_attenuation = 50; 
    window = transpose(chebwin(num_samples, sidelobe_attenuation));

    doppler_filter_bank = zeros(num_samples, filter_order);
    for i = 1:filter_order
        doppler_filter_bank(:, i) = fft(window.*exp(-j*pi*i*(sample_indices/filter_order)));
    end
    output_sig = ifft(doppler_filter_bank * transpose(fft(input_sig)));
end
