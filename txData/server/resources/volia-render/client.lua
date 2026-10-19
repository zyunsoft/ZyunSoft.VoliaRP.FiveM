AddEventHandler('onClientResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    VoliaPreviewInterface.onResourceStop()
    VoliaPreviewRunner.onResourceStop()
end)
