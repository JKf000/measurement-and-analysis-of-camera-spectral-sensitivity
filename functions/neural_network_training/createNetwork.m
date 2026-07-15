function dlnet = createNetwork(inputSize, outputSize)
    layers = [
        featureInputLayer(inputSize,'Normalization','none','Name','input')
        fullyConnectedLayer(60,'Name','fc1')
        leakyReluLayer(0.01,'Name','lrelu1')
        fullyConnectedLayer(40,'Name','fc2')
        leakyReluLayer(0.01,'Name','lrelu2')
        fullyConnectedLayer(40,'Name','fc3')
        leakyReluLayer(0.01,'Name','lrelu3')
        fullyConnectedLayer(outputSize,'Name','fc_out')
    ];
    dlnet = dlnetwork(layers);
end
