function [output_sig, zero_doppler_filter] = zero_doppler_filter(input_sig)
    num_samples = size(input_sig, 1);

    sidelobe_attenuation = 50; 
    zero_doppler_filter = transpose(chebwin(num_samples, sidelobe_attenuation));
    
    output_sig = ifft(zero_doppler_filter .* transpose(fft(input_sig)));
end