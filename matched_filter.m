function output_sig = matched_filter(input_sig, ref_sig)   
    output_sig = ifft(fft(input_sig, [], 1) .* fft(conj(fliplr(ref_sig)), [], 1), [], 1);
end
