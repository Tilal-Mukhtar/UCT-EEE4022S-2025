%% Simulation parameters
save_variables = false;

% Radar Signal Parameters
prf = 1e3;                  % Pulse repetition frequency (Hz)
pulse_width = 100e-6;       % Duration of each pulse (s)
bandwidth = 50e6;           % Bandwidth of the LFM signal (Hz)
carrier_frequency = 8.5e9;  % Carrier frequency of the signal (Hz)
is_monostatic = true;       % Monostatic Radar flag
is_coherent = true;         % Phase coherence flag
cpi = 10e-3;                 % Duration of a coherent processing interval (s)
num_pulses = prf*cpi;       % Number of pulses in a CPI

% Radar Transmitter Parameters
tx_sample_rate = 18e9;      % Sample rate for simulating the signal transmission (Hz)
tx_antenna = phased.CosineAntennaElement();
                            % Transmit antenna model
tx_power = 400e6;             % Peak transmit power (W)
tx_gain = 20;               % Transmitter gain (dB)
tx_ant_angle = [0; 0];      % Azimuth and Elevation angle of the tx antenna (°)
tx_pos = [0; 0; 0];         % Cartesian Coordinates of the tx antenna (m)
tx_vel = [0; 0; 0];         % Cartesian Velocity of the tx antenna (m/s)

% Radar Receiver Paremeters
rx_decimation_factor = floor(tx_sample_rate/(2.5*bandwidth)); 
                            % Reduction factor of the sampling rate after signal demodulation
rx_sample_rate = tx_sample_rate/rx_decimation_factor; 
                            % Sampling rate of basedband signal at the receiver
rx_antenna = phased.CosineAntennaElement();
                            % Receiver antenna model
rx_gain = 20;               % Receiver gain (dB)
rx_noise_fig = 0;           % Receiver noise figure (dBi)
rx_ant_angle = [0; 0];      % Azimuth and Elevation angle of the rx antenna (°)
rx_pos = [0; 0; 0];         % Cartesian Coordinates of the rx antenna (m)
rx_vel = [0; 0; 0];         % Cartesian Velocity of the rx antenna (m/s)

% Set rx parameters equal to tx parameters for a monostatic radar
if is_monostatic
    rx_antenna = tx_antenna;
    rx_ant_angle = rx_ant_angle;
    rx_pos = rx_pos;
    rx_vel = rx_vel;
end

% Target Parameters
target_pos = [50e3; 0; 0]; % Cartesian Coordinates of the target (m)      
target_vel = [4; 0; 0];  % Cartesian Velocity of the target (m/s)
target_rcs= 1;              % Target mean radar cross section
target_has_micro_doppler = false;
                            % Target micro doppler flag

% Clutter Parameters
clutter_pos = [20e3; 0; 0];% Cartesian Coordinates of the clutter (m)
clutter_vel = [0; 0; 0];    % Cartesian Velocity of the clutter (m/s)
clutter_rcs = 1;          % Target mean radar cross section
clutter_has_micro_doppler = false;
                            % Clutter micro doppler flag

%% Define LFM Transmission Waveform
lfm_sweep_interval = "Symmetric";
lfm_envelope = "Rectangular";

baseband_lfm_waveform = phased.LinearFMWaveform(SampleRate=rx_sample_rate, ...
    PulseWidth=pulse_width, PRF=prf, SweepBandwidth=bandwidth, ...
    SweepInterval=lfm_sweep_interval, Envelope=lfm_envelope, NumPulses=1);

lfm_waveform = phased.LinearFMWaveform(SampleRate=tx_sample_rate, PulseWidth=pulse_width, ...
    PRF=prf, SweepBandwidth=bandwidth, SweepInterval=lfm_sweep_interval, ...
    Envelope=lfm_envelope, FrequencyOffset=carrier_frequency, NumPulses=num_pulses);

%% Define Transmitter
transmitter=phased.Transmitter(PeakPower=tx_power, Gain=tx_gain, CoherentOnTransmit=is_coherent);

%% Define Radiator
radiator = phased.Radiator(Sensor=tx_antenna, OperatingFrequency=carrier_frequency);

%% Define Free Space
free_space = phased.FreeSpace(SampleRate=tx_sample_rate, OperatingFrequency=carrier_frequency);

%% Define Target
if target_has_micro_doppler
    target_model = "Swerling1";
else
    target_model = "Nonfluctuating";
end
target = phased.RadarTarget(MeanRCS=target_rcs, Model=target_model);

%% Define Clutter
if clutter_has_micro_doppler
    clutter_model = "Swerling1";
else
    clutter_model = "Nonfluctuating";
end
clutter = phased.RadarTarget(MeanRCS=clutter_rcs, Model=clutter_model);

%% Define Collector
collector = phased.Collector(Sensor=rx_antenna, OperatingFrequency=carrier_frequency);

%% Define Receiver
receiver=phased.Receiver(EnableInputPort=true, NoiseFigure=rx_noise_fig, SampleRate=rx_sample_rate, Gain=rx_gain);

%% Simulation

% Create lfm signal
baseband_lfm_sig = baseband_lfm_waveform();

lfm_sig = lfm_waveform();

% Transmit lfm signal
transmitter_sig = transmitter(lfm_sig);

% Radiate lfm signal
radiator_sig = radiator(transmitter_sig, tx_ant_angle);

% Propagate lfm signal through free space
target_tx_propagating_sig = free_space(radiator_sig, tx_pos, target_pos, tx_vel, target_vel);
clutter_tx_propagating_sig = free_space(radiator_sig, tx_pos, clutter_pos, tx_vel, clutter_vel);

% Reflect lfm signal off target
target_reflection_sig = target(target_tx_propagating_sig);

% Reflect lfm signal off clutter
clutter_reflection_sig = clutter(clutter_tx_propagating_sig);

% Propagate reflected signals through free space
target_rx_propagating_sig = free_space(target_reflection_sig, target_pos, rx_pos, target_vel, rx_vel);
clutter_rx_propagating_sig = free_space(clutter_reflection_sig, clutter_pos, rx_pos, clutter_vel, rx_vel);


% Collect reflected signals
collector_sig = collector(target_rx_propagating_sig + clutter_rx_propagating_sig, rx_ant_angle);

% Demodulate received signal down to baseband
num_samples = size(lfm_sig,1);
t = 1/tx_sample_rate * (0:(num_samples-1));
lo_sig = transpose(cos(2*pi*carrier_frequency*t));
mixed_collector_sig = collector_sig .* lo_sig;
[filtered_collector_sig, lowpass_filter] = lowpass(mixed_collector_sig, bandwidth, tx_sample_rate);

% Downsample the demodulated baseband signal
downsampled_collector_sig = downsample(filtered_collector_sig, rx_decimation_factor);


% Store received signal
rectangular_waveform = phased.RectangularWaveform(SampleRate=rx_sample_rate, ...
    PulseWidth=pulse_width, PRF=prf, NumPulses=10);
rx_enable_sig = not(rectangular_waveform());
receiver_sig = receiver(downsampled_collector_sig, rx_enable_sig);
receiver_matrix = reshape(receiver_sig, [size(receiver_sig, 1)/num_pulses, num_pulses]);

if save_variables
    save("simulation_variables\baseband_lfm_sig.mat", "baseband_lfm_sig", "-v7.3");
    save("simulation_variables\lfm_sig.mat", "lfm_sig", "-v7.3");
    save("simulation_variables\transmitter_sig.mat", "transmitter_sig", "-v7.3");
    save("simulation_variables\radiator_sig.mat", "radiator_sig", "-v7.3")
    save("simulation_variables\target_tx_propagating_sig.mat", "target_tx_propagating_sig", "-v7.3")
    save("simulation_variables\clutter_tx_propagating_sig.mat", "clutter_tx_propagating_sig", "-v7.3")
    save("simulation_variables\target_reflection_sig.mat", "target_reflection_sig", "-v7.3");
    save("simulation_variables\clutter_reflection_sig.mat", "clutter_reflection_sig", "-v7.3");
    save("simulation_variables\target_rx_propagating_sig.mat", "target_rx_propagating_sig", "-v7.3")
    save("simulation_variables\clutter_rx_propagating_sig.mat", "clutter_rx_propagating_sig", "-v7.3")
    save("simulation_variables\collector_sig.mat", "collector_sig", "-v7.3");
    save("simulation_variables\lo_sig.mat", "lo_sig", "-v7.3");
    save("simulation_variables\mixed_collector_sig.mat", "mixed_collector_sig", "-v7.3");
    save("simulation_variables\filtered_collector_sig.mat", "filtered_collector_sig", "-v7.3");
    save("simulation_variables\downsampled_collector_sig.mat", "downsampled_collector_sig", "-v7.3");
    save("simulation_variables\rx_enable_sig.mat", "rx_enable_sig", "-v7.3");
    save("simulation_variables\receiver_sig.mat", "receiver_sig", "-v7.3");
    save("simulation_variables\receiver_matrix.mat", "receiver_matrix", "-v7.3");
end
