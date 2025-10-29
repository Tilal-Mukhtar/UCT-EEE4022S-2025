function clutter_map(input_sig)
    forgetting_factor = 0.7;
    scaling_factor = 1;

    load("clutter_map.mat", clutter_map);
    clutter_map = forgetting_factor*map + (1-forgetting_factor)*scaling_factor*input_sig;
    save("clutter_map.mat", clutter_map)
end