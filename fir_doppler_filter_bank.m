


order = 10;
filter_num = 1;
sidelobe_attenuation = 50; 
window = transpose(chebwin(order+1, sidelobe_attenuation));
sample_indices = 1:;
doppler_filter = window.*exp(-j*pi*filter_num*(sample_indices/order));